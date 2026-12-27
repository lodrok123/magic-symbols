class_name SetaVenenoVfx
extends Node3D

## SETA VENENOSA SEMBRADA (27/12/2026; lámina docs/conceptos/chaman_druida/lamina_seta.png). El origen es la base; se escala desde el suelo. Solo dibujo: el juego decide cuándo
## brota, avisa, exhala, arde, se moja o se marchita.
## API:  var s := SetaVenenoVfx.new(); padre.add_child(s); s.montar(0.9)
##       s.brotar()          salpicadura + crece con rebote (diminuta 0,25 s, a su tamaño en 0,6 s más)
##       s.hinchar(k)        0..1, cada fotograma durante el aviso (si se deja de llamar, se deshincha)
##       s.exhalar()         «puf»: se encoge y salen 4 chorros de gas a ras de suelo (~1 s); la nube grande la pone el juego
##       s.arder(segundos)   llamas de FuegoToy, el sombrero se carboniza; al acabar llama sola a destruir()
##       s.destruir()        trozos carbonizados, ceniza y brasas; se libera
##       s.mojar(segundos)   húmeda con gotas y charco (si ardía, se apaga); s.secar()
##       s.marchitar()       parda y caída; se queda y se deshace; se libera
## Señal `terminada` justo antes de liberarse. `estado()` para las pruebas.

signal terminada

const SH: String = "res://presentacion/vfx/toy/seta_veneno.gdshader"
const SH_CHARCO: String = "res://presentacion/vfx/toy/charco_veneno.gdshader"
const SH_BULTO: String = "res://presentacion/vfx/toy/bulto_gas.gdshader"

## Colores (27/12/2026, tomados de la lámina: morado y motas; los verdes, de NubeVenenoVfx / ImpactoVeneno)
const MORADO: Color = Color(0.24, 0.085, 0.23)          ## ≈ #5E2B63
const MORADO_SOMBRA: Color = Color(0.11, 0.035, 0.13)
const MORADO_BORDE: Color = Color(0.40, 0.18, 0.37)
const MOTA: Color = Color(0.70, 0.90, 0.05)          ## ≈ #C6F02E
const MOTA_SOMBRA: Color = Color(0.32, 0.52, 0.02)
const MOTA_LUZ: Color = Color(0.90, 1.0, 0.40)
const PIE: Color = Color(0.86, 0.77, 0.58)
const PIE_SOMBRA: Color = Color(0.58, 0.47, 0.33)
const LAMINA: Color = Color(0.76, 0.80, 0.38)
const LAMINA_SOMBRA: Color = Color(0.40, 0.42, 0.18)
const PARDO: Color = Color(0.34, 0.25, 0.19)
const CAE_BORDE: float = 0.15           ## × alto: cuánto cuelga el borde del sombrero marchito (27/12/2026)

const T_DIMINUTA: float = 0.25          ## s que se queda diminuta en el charco (27/12/2026)
const T_CRECE: float = 0.6              ## s que tarda en crecer (27/12/2026)
const T_PUF: float = 0.35               ## s del encogerse y volver
const T_GAS: float = 1.0                ## s que duran los chorros de gas (27/12/2026)
const N_CHORROS: int = 4
const ANG_CHORROS: Array = [-72.0, -26.0, 30.0, 80.0]     ## grados desde +Z (la cámara)
const BULTOS_CORRO: int = 44            ## bocanadas de la rosquilla de humo a ras de suelo, en dos aros (27/12/2026)
const BULTOS_CRESTA: int = 24           ## bocanadas pequeñas que deshilachan el borde de fuera
const FUEGO_RADIO: float = 0.58       ## × alto de la seta: semieje X y Z del fuego del centro (27/12/2026, cuarta vuelta: en proporción, como los que arden sin bandas)
const FUEGO_ALTO: float = 2.05        ## × alto: su altura, desde el suelo
const FUEGO_LADO: Vector3 = Vector3(0.40, 1.34, 0.40)     ## × alto: semiejes de los dos de los lados, más bajos (juntos, silueta ancha abajo y en punta arriba)
const FUEGO_LADO_SITIO: Vector2 = Vector2(0.56, -0.22)    ## × alto: cuánto a cada lado y cuánto por delante (negativo = detrás)
const FUEGO_ATRAS: float = -0.58      ## × alto: el fuego grande, detrás del pie (su cara de delante queda en el eje de la seta)
const ALFA_CONO: float = 0.545          ## opacidad del cono del chorro en la boca (27/12/2026)
const ALFA_GAS: float = 0.545           ## tope de opacidad acumulada del gas (regla del proyecto)
const T_DESMORONA: float = 1.8          ## s de trozos y brasas tras destruir()
const T_MARCHITA: float = 0.7           ## s en ponerse parda
const T_MARCHITA_QUIETA: float = 2.2    ## s parda antes de deshacerse
const T_MARCHITA_FIN: float = 0.6       ## s deshaciéndose
const ARCO_DESDE: float = 0.6           ## k a partir de la que tiembla y salen los arcos

var alto: float = 0.9
var estado_actual: String = "oculta"    ## oculta · brotando · sana · hinchada · exhalando · ardiendo · mojada · marchita · desmoronando

var _cuerpo: Node3D = null              ## todo el vegetal (se escala desde el suelo)
var _sombrero: Node3D = null
var _mat_som: ShaderMaterial = null
var _mat_pie: ShaderMaterial = null
var _mat_lam: ShaderMaterial = null
var _mats_mota: Array = []
var _motas: Array = []
var _mats: Array = []
var _halo: MeshInstance3D = null
var _mat_halo: ShaderMaterial = null
var _gotas_base: Array = []
var _arcos: Node3D = null
var _mat_arcos: StandardMaterial3D = null
var _luz: OmniLight3D = null
var _t: float = 0.0
var _t_estado: float = 0.0
var _k: float = 0.0
var _k_pedida: float = 0.0
var _sin_hinchar: float = 9.0
var _t_puf: float = 9.0
# gas
var _conos: Array = []
var _bultos: MultiMeshInstance3D = null
var _t_gas: float = 9.0
var _alfa_cono: float = 0.0
var _alfa_acum: float = 0.0
# fuego
var _llamas: Array = []
var _arde_dura: float = 0.0
var _carbon: float = 0.0
var _brasa: float = 0.0
var _chispas: NaturalezaManchas = null
var _restos: Array = []                 ## trozos {nodo, v, giro}
var _carbones: Node3D = null
var _mat_brasa: StandardMaterial3D = null
# agua
var _agua: Node3D = null
var _mat_charco_agua: ShaderMaterial = null
var _gotas_cap: MultiMeshInstance3D = null
var _goteo: MultiMeshInstance3D = null
var _moja_dura: float = 0.0
var _mojado: float = 0.0
var _mustio: float = 0.0
var _rng := RandomNumberGenerator.new()

## Perfiles (radio, altura) en fracciones del alto. 27/12/2026: cúpula casi de media esfera con borde grueso, cóncava por debajo; las láminas van DENTRO, del pie al borde.
const PERFIL_PIE: Array = [Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.225, 0.035), Vector2(0.228, 0.095), Vector2(0.195, 0.175), Vector2(0.162, 0.28), Vector2(0.150, 0.41), Vector2(0.152, 0.53), Vector2(0.170, 0.63), Vector2(0.205, 0.68), Vector2(0.255, 0.715)]
const PERFIL_CUPULA: Array = [Vector2(0.515, 0.490), Vector2(0.548, 0.520), Vector2(0.556, 0.585), Vector2(0.535, 0.675), Vector2(0.488, 0.775), Vector2(0.412, 0.872), Vector2(0.305, 0.948), Vector2(0.165, 0.992), Vector2(0.0, 1.0)]
const PERFIL_LABIO: Array = [Vector2(0.435, 0.530), Vector2(0.458, 0.496), Vector2(0.488, 0.482)]      ## el canto grueso, por debajo
const PERFIL_LAMINAS: Array = [Vector2(0.15, 0.735), Vector2(0.22, 0.718), Vector2(0.30, 0.675), Vector2(0.375, 0.610), Vector2(0.440, 0.527)]
## [azimut (grados), distancia al pie (× alto), tamaño (× alto)]
const SITIOS_GOTA: Array = [[-72.0, 0.50, 0.045], [-58.0, 0.62, 0.022], [66.0, 0.46, 0.030], [84.0, 0.58, 0.016], [28.0, 0.36, 0.014], [-20.0, 0.40, 0.012]]
const GOTAS_COPA: Array = [[-55.0, 0.86, 0.14, 0.8], [-18.0, 0.97, 0.11, 0.7], [-96.0, 0.50, 0.13, 1.3], [70.0, 0.78, 0.11, 1.0], [-64.0, 0.03, 0.12, 1.7], [-22.0, 0.0, 0.10, 2.3],
	[24.0, 0.02, 0.11, 2.0], [66.0, 0.04, 0.12, 1.7], [104.0, 0.06, 0.10, 1.6], [-112.0, 0.05, 0.09, 1.7]]
const INCLINA_SOMBRERO: float = 0.34     ## rad: el sombrero echado atrás (se ven las láminas por delante, como en la lámina)
## [azimut (grados desde +Z), punto de la cúpula (0..1), radio de la mota (× alto)]
const SITIOS_MOTA: Array = [[6.0, 0.91, 0.145], [-66.0, 0.36, 0.092], [42.0, 0.34, 0.105], [14.0, 0.56, 0.034], [-34.0, 0.56, 0.060], [82.0, 0.44, 0.080], [-128.0, 0.70, 0.062], [122.0, 0.72, 0.055], [180.0, 0.45, 0.09]]


func montar(alto_u: float = 0.9) -> void:
	alto = maxf(alto_u, 0.2)
	if _cuerpo != null:
		return
	_rng.seed = 27122026
	_cuerpo = Node3D.new()
	_cuerpo.name = "Cuerpo"
	add_child(_cuerpo)
	_mat_pie = _material(1, PIE, PIE_SOMBRA, PIE)
	_cuerpo.add_child(_torno("Pie", PERFIL_PIE, _mat_pie, 0.012))
	_sombrero = Node3D.new()
	_sombrero.name = "Sombrero"
	_sombrero.position.y = 0.55 * alto
	_cuerpo.add_child(_sombrero)
	var dentro := Node3D.new()                    # para que el sombrero se escale y se incline desde su borde
	dentro.position.y = -0.55 * alto
	_sombrero.add_child(dentro)
	_mat_som = _material(0, MORADO, MORADO_SOMBRA, MORADO_BORDE)
	_mat_lam = _material(2, LAMINA, LAMINA_SOMBRA, LAMINA)
	dentro.add_child(_torno("Copa", PERFIL_LABIO + PERFIL_CUPULA, _mat_som, 0.008))
	dentro.add_child(_torno("Laminas", PERFIL_LAMINAS, _mat_lam, 0.0))
	var esf := SphereMesh.new()
	esf.radius = 1.0
	esf.height = 2.0
	esf.radial_segments = 16
	esf.rings = 8
	for s in SITIOS_MOTA:
		var d: Array = _en_sombrero(deg_to_rad(float(s[0])), float(s[1]))
		var m: ShaderMaterial = _material(3, MOTA, MOTA_SOMBRA, MOTA_LUZ)
		var mi := MeshInstance3D.new()
		mi.name = "Mota%d" % _motas.size()
		mi.mesh = esf
		mi.material_override = m
		var r: float = float(s[2]) * alto
		var n: Vector3 = d[1]
		var bas := Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3(r, r * 0.66, r))
		mi.transform = Transform3D(bas, (d[0] as Vector3) + n * r * 0.12)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dentro.add_child(mi)
		_motas.append(mi)
		_mats_mota.append(m)
	var huecos := PackedVector4Array()
	for s in SITIOS_MOTA:
		var p: Vector3 = _en_sombrero(deg_to_rad(float(s[0])), float(s[1]))[0]
		huecos.append(Vector4(p.x, p.y, p.z, float(s[2]) * alto))
	_mat_som.set_shader_parameter("motas", huecos)
	_mat_som.set_shader_parameter("n_motas", huecos.size())
	# resplandor del suelo y gotitas lima al pie
	_mat_halo = ShaderMaterial.new()
	_mat_halo.shader = load(SH_CHARCO) as Shader
	_mat_halo.set_shader_parameter("modo", 1)
	_mat_halo.set_shader_parameter("color", ImpactoVeneno.LIMA)
	_mat_halo.set_shader_parameter("color_claro", ImpactoVeneno.LIMA_CLARO)
	_mat_halo.set_shader_parameter("alfa", 0.0)
	_halo = _plano("Resplandor", alto * 1.15, _mat_halo, 0.02)
	add_child(_halo)
	# gotitas brillantes sueltas alrededor del pie (con su punto de luz)
	var mg_gota: StandardMaterial3D = _plano_color(ImpactoVeneno.LIMA.darkened(0.12), 1.0, false)
	var mg_luz: StandardMaterial3D = _plano_color(Color(0.95, 1.0, 0.80), 1.0, false)
	for i in SITIOS_GOTA.size():
		var sg: Array = SITIOS_GOTA[i]
		var a: float = deg_to_rad(float(sg[0]))
		var tam: float = alto * float(sg[2])
		var g := MeshInstance3D.new()
		g.name = "GotaBase%d" % i
		g.mesh = esf
		g.position = Vector3(sin(a), 0.0, cos(a)) * alto * float(sg[1]) + Vector3(0, tam * 0.3, 0)
		g.scale = Vector3(tam * 1.4, tam * 0.75, tam)
		g.material_override = mg_gota
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		var punto := MeshInstance3D.new()
		punto.mesh = esf
		punto.material_override = mg_luz
		punto.position = Vector3(-0.3, 0.75, 0.45)
		punto.scale = Vector3(0.2, 0.22, 0.2)
		punto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(punto)
		_gotas_base.append(g)
	_montar_arcos()
	_luz = OmniLight3D.new()
	_luz.name = "Luz"
	_luz.light_color = NubeVenenoVfx.VERDE_CLARO
	_luz.light_energy = 0.0
	_luz.omni_range = alto * 1.8
	_luz.shadow_enabled = false
	_luz.position = Vector3(0, alto * 0.3, alto * 0.25)
	add_child(_luz)
	_chispas = NaturalezaManchas.new()
	_chispas.name = "Chispas"
	add_child(_chispas)
	_chispas.montar(48, 0.4, 0.5)
	estado_actual = "sana"
	_pintar(0.0)


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

func _material(parte: int, base: Color, sombra: Color, borde: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SH) as Shader
	m.set_shader_parameter("parte", parte)
	m.set_shader_parameter("color_base", base)
	m.set_shader_parameter("color_sombra", sombra)
	m.set_shader_parameter("color_borde", borde)
	m.set_shader_parameter("color_mustio", PARDO)
	m.set_shader_parameter("cae", CAE_BORDE)
	m.set_shader_parameter("color_agua", AguaPaletaRef.SOMERO)
	m.set_shader_parameter("alto", alto)
	_mats.append(m)
	return m


const AguaPaletaRef = preload("res://presentacion/vfx/toy/agua_paleta.gd")


## Pieza de revolución a partir de un perfil (radio, altura) en fracciones del alto; `bulto` = irregularidad del contorno.
func _torno(nombre: String, perfil: Array, mat: Material, bulto: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 40
	var filas: Array = _suavizar(perfil)
	for k in filas.size():
		var p: Vector2 = filas[k]
		var ant: Vector2 = filas[maxi(k - 1, 0)]
		var sig: Vector2 = filas[mini(k + 1, filas.size() - 1)]
		var t: Vector2 = (sig - ant).normalized()
		var nr: Vector2 = Vector2(t.y, -t.x)          # normal hacia fuera en (radio, altura)
		for i in n + 1:
			var a: float = float(i) / float(n) * TAU
			var onda: float = bulto * (sin(a * 3.0 + p.y * 9.0) + 0.6 * sin(a * 7.0 - p.y * 5.0))
			var r: float = maxf(p.x + onda * minf(p.x * 4.0, 1.0), 0.0)
			var nor := Vector3(cos(a) * nr.x, nr.y, sin(a) * nr.x)
			if p.x <= 0.001:
				nor = Vector3.UP if nr.y >= 0.0 else Vector3.DOWN
			st.set_normal(nor.normalized())
			st.add_vertex(Vector3(cos(a) * r, p.y, sin(a) * r) * alto)
	for k in filas.size() - 1:
		for i in n:
			var a0: int = k * (n + 1) + i
			var b0: int = (k + 1) * (n + 1) + i
			st.add_index(a0)
			st.add_index(a0 + 1)
			st.add_index(b0 + 1)
			st.add_index(a0)
			st.add_index(b0 + 1)
			st.add_index(b0)
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func _suavizar(perfil: Array) -> Array:
	var r: Array = []
	for k in perfil.size() - 1:
		var p0: Vector2 = perfil[maxi(k - 1, 0)]
		var p1: Vector2 = perfil[k]
		var p2: Vector2 = perfil[k + 1]
		var p3: Vector2 = perfil[mini(k + 2, perfil.size() - 1)]
		for j in 3:
			var u: float = float(j) / 3.0
			var q: Vector2 = p1.cubic_interpolate(p2, p0, p3, u)
			q.x = maxf(q.x, 0.0)
			r.append(q)
	r.append(perfil[perfil.size() - 1])
	return r


## [posición, normal] sobre la copa: azimut desde +Z y `u` 0 = borde, 1 = cima.
func _en_sombrero(az: float, u: float) -> Array:
	var n: int = PERFIL_CUPULA.size() - 2
	var f: float = clampf(u, 0.0, 0.999) * float(n) + 1.0
	var k: int = mini(int(f), PERFIL_CUPULA.size() - 2)
	var p: Vector2 = (PERFIL_CUPULA[k] as Vector2).lerp(PERFIL_CUPULA[k + 1], f - float(k))
	var t: Vector2 = ((PERFIL_CUPULA[k + 1] as Vector2) - (PERFIL_CUPULA[maxi(k - 1, 0)] as Vector2)).normalized()
	var nr := Vector2(t.y, -t.x)
	var d := Vector3(sin(az), 0.0, cos(az))
	var nor := (d * nr.x + Vector3.UP * nr.y).normalized()
	return [(d * p.x + Vector3.UP * p.y) * alto, nor]


func _plano(nombre: String, lado: float, mat: Material, y: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(lado, lado)
	q.orientation = PlaneMesh.FACE_Y
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = q
	mi.material_override = mat
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _plano_color(c: Color, a: float, aditivo: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if a < 1.0 or aditivo:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if aditivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c.r, c.g, c.b, a)
	return m


## Dos pares de arcos de vibración a los lados del sombrero (miran a la cámara).
func _montar_arcos() -> void:
	_arcos = Node3D.new()
	_arcos.name = "Arcos"
	_arcos.position.y = alto * 0.72
	add_child(_arcos)
	_mat_arcos = _plano_color(Color(0.62, 0.84, 0.20), 0.9, false)
	_mat_arcos.render_priority = 3
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado in [-1.0, 1.0]:
		for j in 2:
			var cx: float = lado * alto * (0.57 + 0.14 * j)
			var r: float = alto * (0.25 + 0.04 * j)
			var ap: float = deg_to_rad(44.0 - 4.0 * j)
			var n: int = 12
			for i in n:
				var pts: Array = []
				for q in [i, i + 1]:
					var u: float = float(q) / float(n)
					var a: float = lerpf(-ap, ap, u)
					var g: float = alto * 0.038 * sin(PI * clampf(u, 0.04, 0.96))
					pts.append(Vector3(cx + lado * cos(a) * (r - g * 0.5), sin(a) * r, 0.0))
					pts.append(Vector3(cx + lado * cos(a) * (r + g * 0.5), sin(a) * r, 0.0))
				for v in [pts[0], pts[1], pts[3], pts[0], pts[3], pts[2]]:
					im.surface_add_vertex(v)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = _mat_arcos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arcos.add_child(mi)
	_arcos.visible = false


# ------------------------------------------------------------------ órdenes ------------------------------------------------------------------

func brotar() -> void:
	montar(alto)
	_cambiar("brotando")
	_cuerpo.visible = true
	ImpactoVeneno.crear(self, global_position if is_inside_tree() else position, alto * 0.72, false, 1.9)
	_pintar(0.0)


func hinchar(k: float) -> void:
	if _muerta():
		return
	_k_pedida = clampf(k, 0.0, 1.0)
	_sin_hinchar = 0.0
	if estado_actual in ["sana", "exhalando", "hinchada"] and _k_pedida > 0.02:
		estado_actual = "hinchada"


func exhalar() -> void:
	if _muerta() or estado_actual == "ardiendo" or estado_actual == "mojada":
		return
	_cambiar("exhalando")
	_k = 0.0
	_k_pedida = 0.0
	_t_puf = 0.0
	_t_gas = 0.0
	_montar_gas()


func arder(segundos: float = 3.0) -> void:
	if _muerta() or estado_actual == "ardiendo":
		return
	if estado_actual == "mojada":
		_quitar_agua()
		_moja_dura = 0.0
	_cambiar("ardiendo")
	_arde_dura = maxf(segundos, 0.3)
	_k_pedida = 0.0
	# 27/12/2026: UN solo fuego que envuelve la seta, como arde cualquier objeto del juego (VfxReaccion3D.llamas_cuerpo: llama vertical de FuegoToy sin las piezas de suelo).
	# Va a su tamaño (sin escalar el nodo: escalado sin proporción salían bandas horizontales).
	_prender("Llama", Vector3(0.0, 0.0, FUEGO_ATRAS), Vector3(FUEGO_RADIO, FUEGO_ALTO, FUEGO_RADIO))        # el del centro: detrás, asoma por encima del sombrero
	for lado in [-1.0, 1.0]:                                                                              # los de los lados: asoman junto al sombrero y lamen el pie
		_prender("LlamaIzq" if lado < 0.0 else "LlamaDer", Vector3(FUEGO_LADO_SITIO.x * lado, 0.0, FUEGO_LADO_SITIO.y), FUEGO_LADO)
	_montar_carbones()


## Un fuego de FuegoToy desde sus semiejes (× alto de la seta), como `VfxReaccion3D.llama_vertical`. Siempre en proporción alto ≈ 3 × semieje: aplastados sacaban bandas.
func _prender(nombre: String, sitio: Vector3, semiejes: Vector3) -> void:
	var f := FuegoToy.new()
	f.llama_de_objeto = true
	f.position = sitio * alto
	f.definir(FuegoToy.Figura.PILAR, semiejes.x * alto, semiejes.y * alto, semiejes.z * alto)
	f.luz = 0.0
	f.chispas = 0.25
	add_child(f)
	f.lanzar(-1.0)
	f.name = nombre
	ArdiendoToy.quitar_suelo(f)
	for n in ["Cuerpo/BaseLenguas", "Cuerpo/Lenguas", "Cuerpo/Resplandor"]:          # las láminas planas (Lenguas y BaseLenguas) daban las franjas horizontales junto al pie; el resplandor, un cartel
		var parte: Node3D = f.get_node_or_null(n) as Node3D
		if parte != null:
			parte.visible = false
	for h in f.find_children("*", "", true, false):          # los aros que laten en la base del pilar (PilarAdornoToy) tampoco
		if h.get_script() != null and String(h.get_script().resource_path).ends_with("pilar_adorno_toy.gd"):
			(h as Node3D).visible = false
	_llamas.append(f)


func destruir() -> void:
	if estado_actual == "desmoronando" or _cuerpo == null:
		return
	_cambiar("desmoronando")
	_apagar_llamas()
	_quitar_agua()
	_cuerpo.visible = false
	_arcos.visible = false
	for g in _gotas_base:
		(g as Node3D).visible = false
	_montar_carbones()
	var caja := SphereMesh.new()
	caja.radius = 1.0
	caja.height = 2.0
	caja.radial_segments = 6
	caja.rings = 3
	for i in 18:
		var a: float = _rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var mi := MeshInstance3D.new()
		mi.mesh = caja
		var m: ShaderMaterial = _material(0, MORADO, MORADO_SOMBRA, MORADO_BORDE)
		m.set_shader_parameter("carbon", 1.0)
		m.set_shader_parameter("brasa", 1.0)
		mi.material_override = m
		var tam: float = alto * _rng.randf_range(0.05, 0.13)
		mi.scale = Vector3(tam, tam * _rng.randf_range(0.5, 0.9), tam * _rng.randf_range(0.7, 1.2))
		mi.position = d * alto * _rng.randf_range(0.05, 0.35) + Vector3(0, alto * _rng.randf_range(0.15, 0.85), 0)
		add_child(mi)
		_restos.append({"nodo": mi, "v": d * _rng.randf_range(0.2, 1.0) + Vector3(0, _rng.randf_range(0.0, 1.4), 0), "giro": Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), "m": m, "quieto": false})
	for i in 14:
		var a: float = _rng.randf() * TAU
		_chispas.emitir(global_position + Vector3(cos(a) * 0.15, 0.2, sin(a) * 0.15) * alto, Vector3(cos(a) * 0.5, _rng.randf_range(0.2, 0.7), sin(a) * 0.5), _rng.randf_range(0.8, 1.4), 0.22 * alto, 0.5 * alto, Color(0.34, 0.30, 0.28), Color(0.20, 0.18, 0.17), 0.45)


func mojar(segundos: float = 8.0) -> void:
	if _muerta():
		return
	if estado_actual == "ardiendo":
		_apagar_llamas()
		if _carbones != null:
			_carbones.queue_free()
			_carbones = null
	_cambiar("mojada")
	_moja_dura = maxf(segundos, 0.1)
	_k_pedida = 0.0
	_montar_agua()


func secar() -> void:
	if estado_actual != "mojada":
		return
	_quitar_agua()
	_cambiar("sana")


func marchitar() -> void:
	if estado_actual == "desmoronando" or estado_actual == "marchita" or _cuerpo == null:
		return
	_apagar_llamas()
	_quitar_agua()
	_cambiar("marchita")
	_cuerpo.visible = true
	_k_pedida = 0.0
	_t_gas = 9.0


func _muerta() -> bool:
	return estado_actual == "desmoronando" or estado_actual == "marchita" or _cuerpo == null


func _cambiar(e: String) -> void:
	estado_actual = e
	_t_estado = 0.0


# ------------------------------------------------------------------ gas ------------------------------------------------------------------

func _montar_gas() -> void:
	if _bultos != null:
		return
	for i in N_CHORROS:
		var mi := MeshInstance3D.new()
		mi.name = "Chorro%d" % i
		mi.mesh = _cono_chorro()
		var m := ShaderMaterial.new()
		m.shader = load("res://presentacion/vfx/toy/chorro_gas.gdshader") as Shader
		m.render_priority = 2
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var az: float = deg_to_rad(float(ANG_CHORROS[i]))
		var d := Vector3(sin(az), 0, cos(az))
		var ini: Vector3 = d * alto * 0.20 + Vector3(0, alto * 0.54, 0)
		var fin: Vector3 = d * alto * 0.98 + Vector3(0, alto * 0.07, 0)
		mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (fin - ini).normalized())), ini)
		mi.set_meta("largo", ini.distance_to(fin))
		add_child(mi)
		_conos.append(mi)
	_bultos = NaturalezaManchas.crear_mm("Gas", BULTOS_CORRO + BULTOS_CRESTA)
	var mg := ShaderMaterial.new()
	mg.shader = load(SH_BULTO) as Shader
	mg.set_shader_parameter("color_sombra", Color(0.22, 0.34, 0.03))       # los tonos del cúmulo del impacto: oliva abajo, lima arriba
	mg.set_shader_parameter("color_luz", Color(0.86, 1.0, 0.16))
	mg.set_shader_parameter("bultitos", 0.85)
	_bultos.material_override = mg
	add_child(_bultos)


## Cono del chorro: fino y casi blanco en la boca, se abre en lima y se apaga al llegar al corro (1 u de largo sobre +Y).
const PERFIL_CONO: Array = [[0.0, 0.03, 1.0], [0.3, 0.095, 0.95], [0.65, 0.17, 0.66], [1.0, 0.24, 0.0]]     ## [largo, radio (× alto), opacidad]

func _cono_chorro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 16
	var boca := Color(0.82, 1.0, 0.20)
	for k in PERFIL_CONO.size() - 1:
		for i in n:
			for c in [[k, i], [k, i + 1], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k + 1, i]]:
				var p: Array = PERFIL_CONO[c[0]]
				var a: float = float(c[1]) / float(n) * TAU
				var col: Color = boca.lerp(Color(0.34, 0.66, 0.02), smoothstep(0.0, 0.85, float(p[0])))
				col.a = float(p[2])
				st.set_color(col.srgb_to_linear())
				st.set_uv(Vector2(float(c[1]) / float(n), float(p[0])))
				st.set_normal(Vector3(cos(a), 0.0, sin(a)).normalized())
				st.add_vertex(Vector3(cos(a) * float(p[1]) * alto, float(p[0]), sin(a) * float(p[1]) * alto * 0.7))
	return st.commit()


## Opacidad que pone el chorro a una distancia `r` del eje de la seta (para contarla en el tope).
func _alfa_cono_en(r: float) -> float:
	var t: float = clampf((r / alto - 0.20) / 0.78, 0.0, 1.0)
	for k in PERFIL_CONO.size() - 1:
		var p: Array = PERFIL_CONO[k]
		var q: Array = PERFIL_CONO[k + 1]
		if t <= float(q[0]):
			return _alfa_cono * lerpf(float(p[2]), float(q[2]), inverse_lerp(float(p[0]), float(q[0]), t))
	return 0.0


func _paso_gas(delta: float) -> void:
	_alfa_cono = 0.0
	_alfa_acum = 0.0
	if _bultos == null:
		return
	_t_gas += delta
	var u: float = _t_gas / T_GAS
	if u >= 1.0:
		for c in _conos:
			(c as Node).queue_free()
		_conos.clear()
		_bultos.queue_free()
		_bultos = null
		if estado_actual == "exhalando":
			_cambiar("sana")
		return
	var sale: float = 1.0 - pow(1.0 - clampf(_t_gas / 0.22, 0.0, 1.0), 2.0)
	_alfa_cono = ALFA_CONO * smoothstep(0.0, 0.06, _t_gas) * (1.0 - smoothstep(0.45, 0.8, u))
	for c in _conos:
		var mi: MeshInstance3D = c
		mi.scale = Vector3(1.0, float(mi.get_meta("largo")) * maxf(sale, 0.05), 1.0)
		(mi.material_override as ShaderMaterial).set_shader_parameter("alfa", _alfa_cono)
	var total: int = BULTOS_CORRO + BULTOS_CRESTA
	var pos := PackedVector3Array()
	var tam := PackedFloat32Array()
	var alfa := PackedFloat32Array()
	pos.resize(total)
	tam.resize(total)
	alfa.resize(total)
	var vida: float = smoothstep(0.03, 0.18, _t_gas) * (1.0 - smoothstep(0.55, 1.0, u))
	for i in total:
		var cresta: bool = i >= BULTOS_CORRO
		var n: int = BULTOS_CRESTA if cresta else BULTOS_CORRO
		var j: int = i - BULTOS_CORRO if cresta else i
		var az: float = float(j) / float(n) * TAU + (0.21 if cresta else 0.0)
		var d := Vector3(sin(az), 0, cos(az))
		var azar: float = fposmod(float(i) * 0.618, 1.0)
		var lejos: float = alto * ((1.14 + 0.16 * azar) if cresta else ((0.80 if j % 2 == 0 else 1.00) + 0.10 * azar)) * (0.35 + 0.65 * sale + 0.16 * u)
		tam[i] = alto * ((0.24 + 0.16 * azar) if cresta else (0.36 + 0.18 * fposmod(float(i) * 0.37, 1.0))) * (0.55 + 0.45 * sale + 0.22 * u)
		pos[i] = d * lejos + Vector3(0, tam[i] * (0.26 if cresta else 0.24) + 0.02 * alto + 0.04 * alto * u * u, 0)
		alfa[i] = 0.50 * vida
	# tope de opacidad acumulada (como la nube): donde se apilan, contando el chorro que les llega, se rebaja todo el corro por igual
	var suma := PackedFloat32Array()
	suma.resize(total)
	var rebaja: float = 1.0
	for i in total:
		var libre: float = 1.0
		for j in total:
			var dx: float = pos[i].x - pos[j].x
			var dz: float = pos[i].z - pos[j].z
			if dx * dx + dz * dz < tam[j] * tam[j] * 0.25:          # solo las que de verdad se pisan: con 68 bocanadas, lo demás cuesta
				libre *= 1.0 - alfa[j] * _forma(pos[i], pos[j], tam[j])
		suma[i] = libre
		var queda: float = (1.0 - ALFA_GAS) / (1.0 - _alfa_cono_en(Vector2(pos[i].x, pos[i].z).length()))
		if libre < queda and libre > 0.0:
			rebaja = minf(rebaja, log(minf(queda, 0.999)) / log(libre))
	var mm: MultiMesh = _bultos.multimesh
	var peor: float = _alfa_cono
	for i in total:
		var lleva: float = 1.0 - pow(maxf(suma[i], 0.0001), rebaja)
		peor = maxf(peor, 1.0 - (1.0 - lleva) * (1.0 - _alfa_cono_en(Vector2(pos[i].x, pos[i].z).length())))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * tam[i]), pos[i]))
		var col: Color = Color(0.40, 0.57, 0.04).lerp(Color(0.56, 0.76, 0.06), float(i % 2))
		col.a = alfa[i] * rebaja
		mm.set_instance_color(i, col.srgb_to_linear())
	_alfa_acum = peor


static func _forma(c: Vector3, p: Vector3, tam: float) -> float:
	var d: float = Vector2(c.x - p.x, c.z - p.z).length() / maxf(tam * 0.5, 0.001)
	return 1.0 - smoothstep(0.55, 1.0, d)


# ------------------------------------------------------------------ fuego ------------------------------------------------------------------

func _apagar_llamas() -> void:
	for f in _llamas:
		if f != null and is_instance_valid(f):
			(f as FuegoToy).morir()
	_llamas.clear()


func _montar_carbones() -> void:
	if _carbones != null:
		return
	_carbones = Node3D.new()
	_carbones.name = "Carbones"
	add_child(_carbones)
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.vertex_color_use_as_albedo = true
	negro.vertex_color_is_srgb = true
	_mat_brasa = _plano_color(Color(1.0, 0.36, 0.06), 1.0, false)     # las brasas, de un solo color encendido
	var rocas: Array = [_malla_carbon(3), _malla_carbon(11), _malla_carbon(29)]
	for i in 26:
		var a: float = float(i) * 2.4
		var r: float = alto * _rng.randf_range(0.20, 0.66)
		var mi := MeshInstance3D.new()
		mi.mesh = rocas[i % 3]
		mi.material_override = negro
		var tam: float = alto * _rng.randf_range(0.05, 0.12)
		mi.scale = Vector3(tam, tam * 0.75, tam * _rng.randf_range(0.7, 1.3))
		mi.rotation = Vector3(_rng.randf_range(-0.4, 0.4), a, _rng.randf_range(-0.4, 0.4))
		mi.position = Vector3(cos(a) * r, tam * 0.35, sin(a) * r)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_carbones.add_child(mi)
	# brasas sueltas por el suelo, entre los carbones y más allá
	for i in 34:
		var a: float = float(i) * 2.399963 + 0.7
		var r: float = alto * _rng.randf_range(0.20, 0.95)
		var mi := MeshInstance3D.new()
		mi.mesh = rocas[i % 3]
		mi.material_override = _mat_brasa
		var tam: float = alto * _rng.randf_range(0.016, 0.040)
		mi.scale = Vector3(tam, tam * 0.4, tam * _rng.randf_range(0.6, 2.0))
		mi.rotation.y = a * 1.7
		mi.position = Vector3(cos(a) * r, tam * 0.3 + 0.006, sin(a) * r)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_carbones.add_child(mi)
	# el brillo naranja de debajo del sombrero, delante del pie
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.render_priority = 5
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.42, 0.04, 0.85))
	g.set_color(1, Color(1.0, 0.16, 0.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	halo.albedo_texture = tex
	var q := QuadMesh.new()
	q.size = Vector2(0.95, 0.36) * alto
	var mi_h := MeshInstance3D.new()
	mi_h.name = "BrilloBajo"
	mi_h.mesh = q
	mi_h.material_override = halo
	mi_h.position = Vector3(0.0, 0.52, 0.30) * alto
	mi_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carbones.add_child(mi_h)


## Carbón anguloso: un icosaedro con las puntas a distinta distancia y caras planas.
static func _malla_carbon(semilla: int) -> ArrayMesh:
	var f: float = (1.0 + sqrt(5.0)) * 0.5
	var v: Array = [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f), Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]
	var caras: Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for i in v.size():
		v[i] = (v[i] as Vector3).normalized() * rng.randf_range(0.6, 1.35)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0, caras.size(), 3):
		var a: Vector3 = v[caras[k]]
		var b: Vector3 = v[caras[k + 1]]
		var c: Vector3 = v[caras[k + 2]]
		var n: Vector3 = (b - a).cross(c - a).normalized()
		if n.dot(a + b + c) < 0.0:
			n = -n
		# cada cara con su tono (luz falsa): se ven las aristas
		var luz: float = clampf(n.dot(Vector3(-0.35, 0.85, 0.40).normalized()) * 0.5 + 0.5, 0.0, 1.0)
		var tono: Color = Color(0.055, 0.035, 0.035).lerp(Color(0.34, 0.22, 0.18), luz * luz)
		for p in [a, b, c]:
			st.set_color(tono)
			st.set_normal(n)
			st.add_vertex(p)
	return st.commit()


# ------------------------------------------------------------------ agua ------------------------------------------------------------------

func _montar_agua() -> void:
	if _agua != null:
		return
	_agua = Node3D.new()
	_agua.name = "Agua"
	add_child(_agua)
	_mat_charco_agua = ShaderMaterial.new()
	_mat_charco_agua.shader = load(SH_CHARCO) as Shader
	_mat_charco_agua.set_shader_parameter("modo", 2)
	_mat_charco_agua.set_shader_parameter("color", Color(0.025, 0.045, 0.075))        # suelo mojado: oscuro y con brillo
	_mat_charco_agua.set_shader_parameter("color_borde", Color(0.07, 0.13, 0.20))
	_mat_charco_agua.set_shader_parameter("color_claro", Color(0.50, 0.70, 0.90))
	_mat_charco_agua.set_shader_parameter("semilla", 3.0)
	_agua.add_child(_plano("CharcoAgua", alto * 1.85, _mat_charco_agua, 0.03))
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 12
	esf.rings = 6
	var mg := ShaderMaterial.new()
	mg.shader = load("res://presentacion/vfx/toy/burbuja_veneno.gdshader") as Shader
	mg.set_shader_parameter("canto", AguaPaletaRef.SOMERO.lerp(AguaPaletaRef.CAUSTICAS, 0.3))
	mg.set_shader_parameter("punto_col", Color(0.95, 0.99, 1.0))
	mg.set_shader_parameter("centro", 0.22)
	mg.render_priority = 3
	_gotas_cap = _multi_agua("GotasSombrero", esf, GOTAS_COPA.size(), mg)
	var mh: ShaderMaterial = mg.duplicate() as ShaderMaterial      # el hilo es fino: con el centro transparente no se veía
	mh.set_shader_parameter("centro", 0.85)
	_goteo = _multi_agua("Goteo", _malla_lagrima(), 27 + 20, mh)          # 27 de chorretones + 4 coronitas de salpicadura de 5 púas


## Lágrima: redonda abajo y en punta arriba (diámetro 1, alto 1).
static func _malla_lagrima() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil: Array = [Vector2(0.0, -0.5), Vector2(0.28, -0.47), Vector2(0.45, -0.34), Vector2(0.50, -0.17), Vector2(0.43, 0.02), Vector2(0.28, 0.18), Vector2(0.14, 0.33), Vector2(0.05, 0.44), Vector2(0.0, 0.5)]
	var n: int = 14
	for k in perfil.size():
		var p: Vector2 = perfil[k]
		var t: Vector2 = ((perfil[mini(k + 1, perfil.size() - 1)] as Vector2) - (perfil[maxi(k - 1, 0)] as Vector2)).normalized()
		for i in n + 1:
			var a: float = float(i) / float(n) * TAU
			st.set_normal(Vector3(cos(a) * t.y, -t.x, sin(a) * t.y).normalized())
			st.add_vertex(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	for k in perfil.size() - 1:
		for i in n:
			var a0: int = k * (n + 1) + i
			var b0: int = (k + 1) * (n + 1) + i
			for v in [a0, a0 + 1, b0 + 1, a0, b0 + 1, b0]:
				st.add_index(v)
	return st.commit()


func _multi_agua(nombre: String, malla: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.name = nombre
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	_agua.add_child(mi)
	for i in n:
		NaturalezaManchas.ocultar(mm, i)
	return mi


func _paso_agua() -> void:
	if _agua == null:
		return
	_mat_charco_agua.set_shader_parameter("tiempo", _t_estado)
	_mat_charco_agua.set_shader_parameter("abre", clampf(_t_estado / 0.35, 0.05, 1.0))
	var k: float = clampf(_t_estado / 0.2, 0.0, 1.0)
	var mm: MultiMesh = _gotas_cap.multimesh
	var bas_som: Transform3D = _sombrero.transform * Transform3D(Basis.IDENTITY, Vector3(0, -0.55 * alto, 0))
	# gotas gordas pegadas a la copa (arriba y a los lados, escurridas) y goterones colgando del borde
	# [azimut (grados), punto de la cúpula, ancho (× alto), estirada]
	for i in GOTAS_COPA.size():
		var g: Array = GOTAS_COPA[i]
		var az: float = deg_to_rad(float(g[0]))
		var u: float = float(g[1])
		var d: Array = _en_sombrero(az, u)
		var r: float = alto * float(g[2]) * k * 0.74
		var n: Vector3 = d[1]
		var abajo: Vector3 = (Vector3.DOWN - n * n.dot(Vector3.DOWN))
		abajo = abajo.normalized() if abajo.length() > 0.05 else Vector3(0, 0, 1)
		var bas := Basis(n.cross(abajo).normalized(), -abajo, n.cross(abajo).normalized().cross(-abajo))
		mm.set_instance_transform(i, bas_som * Transform3D(bas * Basis.from_scale(Vector3(r, r * float(g[3]) * 1.15, r * 0.8)), (d[0] as Vector3) + n * r * 0.22))
		mm.set_instance_color(i, AguaPaletaRef.HONDO.srgb_to_linear())
	for i in _goteo.multimesh.instance_count:
		_goteo.multimesh.set_instance_color(i, AguaPaletaRef.HONDO.srgb_to_linear())
	# 9 chorretones: se estiran desde el borde, se sueltan y caen (lágrima + bola + salpicadura)
	var mg: MultiMesh = _goteo.multimesh
	for i in 6:
		var az: float = float(i) / 6.0 * TAU + 0.52
		var d: Array = _en_sombrero(az, 0.0)
		var p0: Vector3 = bas_som * ((d[0] as Vector3) * Vector3(1.04, 1.0, 1.04))
		var f: float = fposmod(_t_estado * (0.55 + 0.04 * float(i % 4)) + float(i) * 0.271, 1.0)
		var largo: float = alto * (0.08 + 0.30 * minf(f / 0.7, 1.0))
		if f < 0.7:
			mg.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(alto * 0.036, largo, alto * 0.036)), p0 - Vector3(0, largo * 0.45, 0)))
			mg.set_instance_transform(9 + i, Transform3D(Basis.from_scale(Vector3(1.0, 1.7, 1.0) * alto * (0.068 + 0.040 * f)), p0 - Vector3(0, largo * 0.95, 0)))
			NaturalezaManchas.ocultar(mg, 18 + i)
		else:
			var v: float = (f - 0.7) / 0.3
			var y: float = lerpf(p0.y - alto * 0.25, 0.05, v * v)
			NaturalezaManchas.ocultar(mg, i)
			mg.set_instance_transform(9 + i, Transform3D(Basis.from_scale(Vector3(alto * 0.085, alto * 0.18, alto * 0.085)), Vector3(p0.x, y, p0.z)))
			var s: float = alto * 0.09 * sin(PI * clampf((v - 0.7) / 0.3, 0.0, 1.0))
			mg.set_instance_transform(18 + i, Transform3D(Basis.from_scale(Vector3(s, s * 1.6, s)), Vector3(p0.x * 1.12, s * 0.7, p0.z * 1.12)))
	# coronitas de salpicadura en el charco
	for c in 2:
		var ac: float = [-1.0, 1.2][c]
		var centro := Vector3(sin(ac), 0, cos(ac)) * alto * (0.62 + 0.08 * float(c % 2))
		var f: float = fposmod(_t_estado * 1.1 + float(c) * 0.31, 1.0)
		var sube: float = sin(PI * clampf(f / 0.75, 0.0, 1.0))
		for j in 5:
			var aj: float = float(j) / 5.0 * TAU
			var fuera := Vector3(cos(aj), 0, sin(aj))
			var largo: float = alto * (0.10 if j > 0 else 0.15) * sube
			var eje: Vector3 = (Vector3.UP + fuera * (0.7 if j > 0 else 0.0)).normalized()
			var bas := Basis(Quaternion(Vector3.UP, eje)) * Basis.from_scale(Vector3(alto * 0.022, maxf(largo, 0.001), alto * 0.022))
			mg.set_instance_transform(27 + c * 5 + j, Transform3D(bas, centro + (fuera * alto * 0.04 if j > 0 else Vector3.ZERO) + eje * largo * 0.5))


func _quitar_agua() -> void:
	if _agua != null:
		_agua.queue_free()
		_agua = null
		_gotas_cap = null
		_goteo = null


# ------------------------------------------------------------------ cada fotograma ------------------------------------------------------------------

func _process(delta: float) -> void:
	avanzar(delta)


func avanzar(delta: float) -> void:
	if _cuerpo == null:
		return
	_t += delta
	_t_estado += delta
	_sin_hinchar += delta
	_t_puf += delta
	if _sin_hinchar > 0.15:
		_k_pedida = 0.0
	_k = move_toward(_k, _k_pedida, delta * 4.0)
	if estado_actual == "hinchada" and _k <= 0.01 and _k_pedida <= 0.01:
		_cambiar("sana")
	_mojado = move_toward(_mojado, 1.0 if estado_actual == "mojada" else 0.0, delta * 4.0)
	_paso_gas(delta)
	match estado_actual:
		"brotando":
			if _t_estado >= T_DIMINUTA + T_CRECE:
				_cambiar("sana")
		"ardiendo":
			_carbon = clampf(_t_estado / (_arde_dura * 0.55), 0.0, 1.0)
			_brasa = move_toward(_brasa, 1.0, delta * 2.0)
			if int(_t * 30.0) % 2 == 0:
				var a: float = _rng.randf() * TAU
				_chispas.emitir(global_position + Vector3(cos(a) * _rng.randf_range(0.2, 0.7), _rng.randf_range(0.2, 1.0), sin(a) * 0.4) * alto, Vector3(cos(a) * 0.3, _rng.randf_range(0.5, 1.4), sin(a) * 0.3), _rng.randf_range(0.4, 0.9), 0.06 * alto, 0.01, Color(1.0, 0.55, 0.15), Color(0.9, 0.18, 0.03), 0.95)
			if _t_estado >= _arde_dura:
				destruir()
		"mojada":
			_carbon = move_toward(_carbon, 0.0, delta * 1.5)
			_brasa = move_toward(_brasa, 0.0, delta * 3.0)
			if _t_estado >= _moja_dura:
				secar()
			else:
				_paso_agua()
		"marchita":
			_mustio = clampf(_t_estado / T_MARCHITA, 0.0, 1.0)
			_carbon = move_toward(_carbon, 0.0, delta)
			if _t_estado >= T_MARCHITA + T_MARCHITA_QUIETA + T_MARCHITA_FIN:
				_fin()
				return
		"desmoronando":
			_paso_restos(delta)
			if _t_estado >= T_DESMORONA:
				_fin()
				return
		_:
			_carbon = move_toward(_carbon, 0.0, delta * 1.0)
			_brasa = move_toward(_brasa, 0.0, delta * 2.0)
	_pintar(delta)


func _fin() -> void:
	set_process(false)
	terminada.emit()
	queue_free()


func _paso_restos(delta: float) -> void:
	var apaga: float = smoothstep(0.6, T_DESMORONA, _t_estado)
	for r in _restos:
		var mi: MeshInstance3D = r["nodo"]
		if not bool(r["quieto"]):
			var v: Vector3 = r["v"]
			v.y -= 7.0 * delta
			mi.position += v * delta
			var g: Vector3 = r["giro"]
			mi.rotation += g * delta
			if mi.position.y <= mi.scale.y * 0.5:
				mi.position.y = mi.scale.y * 0.5
				r["quieto"] = true
			r["v"] = v
		(r["m"] as ShaderMaterial).set_shader_parameter("brasa", 1.0 - apaga)
		(r["m"] as ShaderMaterial).set_shader_parameter("disuelve", smoothstep(T_DESMORONA - 0.45, T_DESMORONA, _t_estado))
	if _carbones != null and _t_estado > T_DESMORONA - 0.4:
		_carbones.scale = Vector3.ONE * maxf(1.0 - (_t_estado - (T_DESMORONA - 0.4)) / 0.4, 0.01)


func _pintar(delta: float) -> void:
	var escala: float = 1.0
	if estado_actual == "brotando":
		var u: float = clampf((_t_estado - T_DIMINUTA) / T_CRECE, 0.0, 1.0)
		var rebote: float = 1.0 + 2.6 * pow(u - 1.0, 3.0) + 1.6 * pow(u - 1.0, 2.0)
		escala = lerpf(0.34 * clampf(_t_estado / 0.12, 0.05, 1.0), 1.0, rebote if u > 0.0 else 0.0)
	var aplasta := Vector3.ONE
	if _t_puf < T_PUF:
		var u: float = _t_puf / T_PUF
		var s: float = sin(u * PI * 2.0) * (1.0 - u)
		aplasta = Vector3(1.0 + 0.22 * s, 1.0 - 0.30 * s, 1.0 + 0.22 * s)
	var tiembla: float = clampf((_k - ARCO_DESDE) / (1.0 - ARCO_DESDE), 0.0, 1.0)
	_cuerpo.scale = Vector3.ONE * escala * aplasta
	_cuerpo.position = Vector3(sin(_t * 47.0), 0.0, sin(_t * 39.0 + 1.0)) * 0.014 * alto * tiembla
	# sombrero: hinchado, mojado o caído
	var hinc := Vector3(1.0 + 0.24 * _k, 1.0 + 0.16 * _k, 1.0 + 0.24 * _k)
	var respira: float = 1.0 + 0.012 * sin(_t * 2.2) * (1.0 - _mustio)
	var caida := Vector3(1.0 + 0.13 * _mustio, 1.0 - 0.02 * _mustio, 1.0 + 0.13 * _mustio)
	_sombrero.scale = hinc * caida * Vector3(respira, 1.0, respira)
	_sombrero.position = Vector3(0.02 * _mustio, 0.55 - 0.10 * _mustio, 0.0) * alto
	_sombrero.rotation = Vector3(lerpf(-INCLINA_SOMBRERO, -0.46, _mustio), 0.0, -0.25 * _mustio - 0.05 * _carbon)
	# materiales
	var arruga: float = maxf(_mustio, _carbon * 0.85)
	for m in [_mat_som, _mat_pie, _mat_lam] + _mats_mota:
		var sm: ShaderMaterial = m
		sm.set_shader_parameter("carbon", _carbon)
		sm.set_shader_parameter("brasa", _brasa)
		sm.set_shader_parameter("mojado", _mojado)
		sm.set_shader_parameter("mustio", _mustio)
		sm.set_shader_parameter("disuelve", smoothstep(T_MARCHITA + T_MARCHITA_QUIETA, T_MARCHITA + T_MARCHITA_QUIETA + T_MARCHITA_FIN, _t_estado) if estado_actual == "marchita" else 0.0)
	_mat_som.set_shader_parameter("arruga", arruga)
	_mat_pie.set_shader_parameter("arruga", arruga * lerpf(0.35, 0.8, _mustio))
	var vivo: float = (1.0 - _carbon) * (1.0 - _mustio)
	var pulso: float = 0.9 + 0.1 * sin(_t * 3.1)
	var e_mota: float = (0.14 * pulso + 0.30 * _k) * vivo * (1.0 - 0.45 * _mojado)
	for i in _mats_mota.size():
		(_mats_mota[i] as ShaderMaterial).set_shader_parameter("brillo", e_mota)
		var mi: MeshInstance3D = _motas[i]
		var r: float = float(SITIOS_MOTA[i][2]) * alto * (1.0 + 0.18 * _k) * (1.0 - 0.10 * _mustio)
		var n: Vector3 = mi.basis.y.normalized()
		if not mi.has_meta("sitio"):
			mi.set_meta("sitio", mi.position)
		var p0: Vector3 = mi.get_meta("sitio")
		mi.position = p0 - Vector3(0, smoothstep(0.20, 0.53, Vector2(p0.x, p0.z).length() / alto) * CAE_BORDE * alto * _mustio, 0)
		mi.basis = Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3(r, r * lerpf(0.66, 0.26, _mustio), r))
	var soplo: float = 0.6 * (1.0 - smoothstep(0.4, 1.0, _t_gas / T_GAS)) if _bultos != null else 0.0
	_mat_lam.set_shader_parameter("brillo", (0.02 + 0.50 * maxf(_k, soplo)) * vivo * (1.0 - _mojado))
	_mat_lam.set_shader_parameter("color_base", LAMINA.lerp(MOTA, maxf(_k, soplo)).lerp(Color(0.30, 0.22, 0.17), _mojado))
	_mat_lam.set_shader_parameter("color_sombra", LAMINA_SOMBRA.lerp(MOTA_SOMBRA, maxf(_k, soplo)).lerp(Color(0.10, 0.07, 0.07), _mojado))
	var sano: float = vivo * (1.0 - _mojado) * (0.0 if estado_actual in ["desmoronando", "oculta"] else 1.0)
	_mat_halo.set_shader_parameter("alfa", (0.09 + 0.15 * _k) * sano * minf(escala * 2.0, 1.0))
	var rebota: float = maxf(_k, soplo) * vivo * (1.0 - _mojado)
	_mat_pie.set_shader_parameter("reflejo", 0.10 * sano + 0.45 * rebota)
	_mat_som.set_shader_parameter("reflejo", 0.85 * rebota)
	for g in _gotas_base:
		(g as Node3D).visible = sano > 0.5 and estado_actual != "brotando"
	_arcos.visible = _k > ARCO_DESDE and vivo > 0.5
	if _arcos.visible:
		var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null:
			_arcos.global_rotation = Vector3(0.0, cam.global_rotation.y, 0.0)
		_arcos.scale = Vector3.ONE * (1.0 + 0.06 * sin(_t * 30.0))
		_mat_arcos.albedo_color.a = 0.95 * tiembla + 0.0
	if estado_actual == "ardiendo":
		_luz.light_color = ArdiendoToy.COLOR_LUZ
		_luz.light_energy = 1.3 + 0.3 * sin(_t * 17.0) * sin(_t * 7.0)
	elif estado_actual == "desmoronando":
		_luz.light_color = ArdiendoToy.COLOR_LUZ
		_luz.light_energy = 0.8 * (1.0 - smoothstep(0.0, T_DESMORONA, _t_estado))
	else:
		_luz.light_color = NubeVenenoVfx.VERDE_CLARO
		_luz.light_energy = (0.25 + 0.85 * _k) * sano


func estado() -> Dictionary:
	return {"estado": estado_actual, "t": _t_estado, "hinchazon": _k, "alto": alto, "escala": _cuerpo.scale.y if _cuerpo != null else 0.0,
		"chorros": _conos.size(), "alfa_gas": _alfa_acum, "alfa_cono": _alfa_cono, "llamas": _llamas.size(), "carbon": _carbon, "mojado": _mojado, "mustio": _mustio,
		"arcos": _arcos.visible if _arcos != null else false, "agua": _agua != null, "restos": _restos.size(), "motas": _motas.size(),
		"brillo_motas": float((_mats_mota[0] as ShaderMaterial).get_shader_parameter("brillo")) if not _mats_mota.is_empty() else 0.0}

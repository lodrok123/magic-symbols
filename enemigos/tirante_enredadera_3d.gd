class_name TiranteEnredadera3D
extends Node3D

## TIRANTE ENREDADERA ↔ ELEMENTAL (6/11, Pablo: «El elemental»; Dueño: Juego). Una línea verde fina del pie de una enredadera viva al pecho del elemental que la conjuró, para que se LEA
## que esa enredadera lo está curando (6 vida/s cada una, `Combate3D.ELEM_CURA_ENREDADERA`). Mientras el elemental está herido, una chispa clara recorre la línea hacia él ("pulsa hacia el
## elemental"); con la vida llena solo queda el hilo, tenue. Lo crea y lo borra `Combate3D._tirantes_elemental` (uno por enredadera VIVA: al arder o deshacerse la enredadera, se va).
## No usa VFX ni materiales nuevos del juego: un cilindro fino y una esfera pequeña, sin sombreado, del verde de la enredadera.

const COLOR: Color = Color(0.35, 0.85, 0.3)
const COLOR_CHISPA: Color = Color(0.8, 1.0, 0.6)
const GROSOR: float = 0.035                       ## u: radio del hilo
const RADIO_CHISPA: float = 0.09
const PERIODO_PULSO: float = 0.9                  ## s que tarda la chispa en ir de la enredadera al elemental
const ALTO_ORIGEN: float = 0.25                   ## u sobre los pies de la enredadera
const ALTO_DESTINO: float = 0.55                  ## fracción de la altura del elemental

var origen: Node3D = null                         ## la enredadera
var destino: Combate3D = null                     ## el elemental
var cura: bool = false                            ## true = el elemental está herido y la chispa corre
var t: float = 0.0
var _hilo: MeshInstance3D = null
var _chispa: MeshInstance3D = null
var _mat_hilo: StandardMaterial3D = null


static func crear(en: Node, p_origen: Node3D, p_destino: Combate3D) -> TiranteEnredadera3D:
	var n := TiranteEnredadera3D.new()
	n.origen = p_origen
	n.destino = p_destino
	n.name = "Tirante_" + str(p_origen.get_instance_id())
	if en != null:
		en.add_child(n)
	n._construir()
	n.actualizar(0.0)
	return n


func _construir() -> void:
	if destino._jefe_elem != null:
		_construir_raiz()
		return
	var cil := CylinderMesh.new()
	cil.top_radius = GROSOR
	cil.bottom_radius = GROSOR
	cil.height = 1.0
	cil.radial_segments = 6
	cil.rings = 1
	_mat_hilo = StandardMaterial3D.new()
	_mat_hilo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_hilo.albedo_color = COLOR
	_mat_hilo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hilo = MeshInstance3D.new()
	_hilo.mesh = cil
	_hilo.material_override = _mat_hilo
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hilo)
	var esf := SphereMesh.new()
	esf.radius = RADIO_CHISPA
	esf.height = RADIO_CHISPA * 2.0
	esf.radial_segments = 8
	esf.rings = 4
	var mc := StandardMaterial3D.new()
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mc.albedo_color = COLOR_CHISPA
	_chispa = MeshInstance3D.new()
	_chispa.mesh = esf
	_chispa.material_override = mc
	_chispa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chispa.visible = false
	add_child(_chispa)


## Extremos del hilo en el mundo: [pie de la enredadera, pecho del elemental]. Vacío si alguno ya no existe.
func extremos() -> Array:
	if origen == null or not is_instance_valid(origen) or destino == null or not is_instance_valid(destino):
		return []
	var a: Vector3 = (origen.global_position if origen.is_inside_tree() else origen.position) + Vector3(0.0, ALTO_ORIGEN, 0.0)
	var b: Vector3 = (destino.global_position if destino.is_inside_tree() else destino.position) + Vector3(0.0, destino.altura * ALTO_DESTINO, 0.0)
	return [a, b]


## Coloca el hilo y la chispa. `delta` avanza el pulso.
func actualizar(delta: float) -> void:
	t += delta
	var e: Array = extremos()
	if e.is_empty():
		return
	var a: Vector3 = e[0]
	var b: Vector3 = e[1]
	if _corteza != null:
		_actualizar_raiz(a, b)
		return
	var v: Vector3 = b - a
	var largo: float = v.length()
	if largo < 0.01:
		return
	cura = destino.health < destino.vida_max
	var y: Vector3 = v / largo
	# Base con +Y a lo largo del hilo (el cilindro mide 1 en Y): cualquier eje perpendicular sirve para completarla.
	var ref: Vector3 = Vector3.RIGHT if absf(y.dot(Vector3.RIGHT)) < 0.95 else Vector3.FORWARD
	var x: Vector3 = ref.cross(y).normalized()
	var z: Vector3 = x.cross(y).normalized()
	var base := Basis(x, y * largo, z)
	var tr := Transform3D(base, (a + b) * 0.5)
	if is_inside_tree():
		_hilo.global_transform = tr
	else:
		_hilo.transform = tr
	# El hilo late despacio; más vivo mientras cura.
	var pulso: float = 0.5 + 0.5 * sin(t * (7.0 if cura else 2.5))
	_mat_hilo.albedo_color = Color(COLOR.r, COLOR.g, COLOR.b, (0.55 + 0.4 * pulso) if cura else (0.3 + 0.12 * pulso))
	_chispa.visible = cura
	if cura:
		var k: float = fmod(t / PERIODO_PULSO, 1.0)
		if is_inside_tree():
			_chispa.global_position = a.lerp(b, k)
		else:
			_chispa.position = a.lerp(b, k)


## Vínculo del jefe. El eje Y local recorre la raíz desde el brote (0) al tronco (1).
static func vestir_madera(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("madera", preload("res://arte/texturas_madera/corteza_metasequoia_128.jpg"))
	mat.set_shader_parameter("relieve", preload("res://arte/texturas_madera/corteza_metasequoia_alto_128.png"))


const MADERA := """
uniform sampler2D madera : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relieve : repeat_enable, filter_linear_mipmap_anisotropic;
vec3 vetas(vec2 uv, out vec3 normal_madera){
	vec2 t = uv;
	t.x += 0.032*sin(t.y*6.28+0.65*sin(uv.x*6.283)) + 0.012*sin(t.y*16.0);
	float h = texture(relieve,t).r;
	vec2 paso = vec2(0.0078125,0.0);
	vec2 grad = vec2(h-texture(relieve,t+paso.xy).r,h-texture(relieve,t+paso.yx).r);
	normal_madera = normalize(vec3(grad*2.35,1.0))*0.5+0.5;
	vec3 base = texture(madera,t).rgb;
	float veta = texture(relieve,t*vec2(2.0,1.45)+vec2(0.4,0.1)).r;
	return mix(base*vec3(1.34,1.42,1.15),vec3(0.53,0.278,0.085),smoothstep(0.32,0.83,0.75*h+0.25*veta)*0.63);
}
"""


const CORTEZA := "shader_type spatial;\nrender_mode cull_disabled;\n" + MADERA + """
uniform float brote = 1.0;
instance uniform float hebra = 0.0;
uniform float savia = -1.0;
uniform float fuego = -1.0;
uniform float giro = 0.0;
uniform float carbon = 0.0;
varying float u;
varying float cresta;
void vertex(){
	u = VERTEX.y + 0.5;
	float longitud = clamp(brote*1.14-0.045*abs(hebra),0.0,1.0);
	u = 1.0-(1.0-u)*longitud;
	VERTEX.y = u-0.5;
	float punta = smoothstep(0.0,0.12,u+longitud-1.0+max(0.0,brote-0.87));
	float a = atan(VERTEX.z, VERTEX.x);
	float onda = sin(16.0*u + giro);
	cresta = 0.5 + 0.5*cos(6.0*a + 3.0*onda + 8.0*u);
	float pulso = 1.0 - smoothstep(0.0,0.18,abs(u-savia));
	VERTEX.xz *= punta*mix(1.0,0.43,abs(hebra))*(0.77 + 0.26*cresta + 0.10*onda + 0.15*pulso);
	VERTEX.x += sin(u*3.14159) * (0.19*sin(u*8.0+giro) + 0.055*onda);
	float curva = sin(u*PI);
	VERTEX.z += curva*(0.11+0.18*cos(u*13.0+giro));
	VERTEX.xz += hebra*vec2(cos(u*15.0+giro),sin(u*15.0+giro))*0.175*curva;
}
void fragment(){
	float paso = u+clamp(brote*1.14-0.045*abs(hebra),0.0,1.0)-1.0;
	float vena = smoothstep(0.63,0.94,cresta);
	vec3 nm;
	vec3 piel = vetas(vec2(UV.x+0.056*sin(10.0*u+giro),u*2.85),nm);
	NORMAL_MAP = nm;
	ROUGHNESS = 0.88;
	ALBEDO = piel * (0.65+0.51*cresta) * (1.0-0.65*carbon);
	piel = piel*0.22 + vena * mix(vec3(0.038,0.09,0.008),vec3(0.38,0.042,0.004),carbon);
	float luz = 1.0-smoothstep(0.0,0.17,abs(u-savia));
	piel += vec3(0.31,1.15,0.12) * luz * (0.38+vena);
	if (brote < 1.0) {
		paso += max(0.0,brote-0.88)*1.6;
		piel += vec3(0.63,1.35,0.045)*(1.0-smoothstep(0.0,0.31,paso)+0.76*vena*(1.0-brote));
	}
	if (fuego >= 0.0) {
		float frente = fuego-u;
		piel = mix(piel,vec3(0.09,0.012,0.002)+vena*vec3(1.45,0.12,0.005),smoothstep(-0.02,0.03,frente));
		piel += vec3(3.0,1.0,0.08)*(1.0-smoothstep(0.0,0.14,abs(frente)));
	}
	EMISSION = piel;
}
"""
static var _shader: Shader
var _corteza: ShaderMaterial
var _aro: MeshInstance3D
var _crece := 1.0
var _fuego := -1.0
var _giro := 0.0


## Cinco hojas plegadas señalan el volumen que sí recibe hechizos.
static var _hojas: ArrayMesh
var _mata: MeshInstance3D


func _crear_hojas() -> void:
	if _hojas == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(5):
			var angulo := TAU * float(i) / 5.0
			var dir := Vector3(cos(angulo), 0.0, sin(angulo))
			var lado := dir.cross(Vector3.UP) * 0.155
			var punta := dir * (0.32 if i % 2 == 0 else 0.48) + Vector3.UP * (0.70 if i % 2 == 0 else 0.45)
			for signo in [-1.0, 1.0]:
				for paso in 10:
					for v in [Vector2(0,0), Vector2(0,1), Vector2(1,0), Vector2(1,0), Vector2(0,1), Vector2(1,1)]:
						var u: float = (float(paso) + v.x) * 0.1
						var curva := sin(PI*u)
						var pliegue: Vector3 = Vector3.UP * curva * (0.12 - 0.074 * v.y)
						var color := Color(0.54,0.79,0.105) if v.y == 0 else Color(0.12,0.36,0.042)
						st.set_color(color.lerp(Color(0.88,0.96,0.27), u*u))
						st.add_vertex(punta*u + pliegue + lado*signo*curva*v.y)
		_hojas = st.commit()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		_hojas.surface_set_material(0, m)
	_mata = MeshInstance3D.new()
	_mata.mesh = _hojas
	_mata.rotation.y = _giro
	add_child(_mata)


func _construir_raiz() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CORTEZA
	_corteza = ShaderMaterial.new()
	_corteza.shader = _shader
	vestir_madera(_corteza)
	_giro = fmod(origen.position.x * 2.8 + origen.position.z, TAU)
	_corteza.set_shader_parameter("giro", _giro)
	var tallo := CylinderMesh.new()
	tallo.bottom_radius = 0.134
	tallo.top_radius = 0.19
	tallo.height = 1.0
	tallo.radial_segments = 48
	tallo.rings = 84
	_hilo = MeshInstance3D.new()
	_hilo.mesh = tallo
	_hilo.extra_cull_margin = 0.5
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hilo.material_override = _corteza
	add_child(_hilo)
	var fibra := tallo.duplicate() as CylinderMesh
	fibra.radial_segments = 12
	for signo: int in [-1,1]:
		var hilo := MeshInstance3D.new()
		hilo.mesh = fibra
		hilo.extra_cull_margin = 0.65
		hilo.material_override = _corteza
		hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hilo.add_child(hilo)
		hilo.set_instance_shader_parameter("hebra",float(signo))
	if origen is Enredadera3D:
		_crear_hojas()
		return
	var anillo := PlaneMesh.new()
	anillo.size = Vector2.ONE*1.85
	_aro = MeshInstance3D.new()
	_aro.mesh = anillo
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://enemigos/sello_frontera.gdshader")
	_aro.material_override = mat
	_aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aro)


func anunciar(k: float) -> void:
	_crece = clampf(k, 0.0, 1.0)
	actualizar(0.0)


func _actualizar_raiz(a: Vector3, b: Vector3) -> void:
	a.y += 0.10 - ALTO_ORIGEN
	b.y += 0.14 - destino.altura * ALTO_DESTINO
	var eje := b - a
	var lado := eje.cross(Vector3.UP).normalized()
	if eje.length_squared() < 0.0001:
		_hilo.visible = false
		return
	_hilo.visible = _crece > 0.001
	if lado.is_zero_approx():
		lado = Vector3.RIGHT
	var arriba := lado.cross(eje.normalized())
	_hilo.global_transform = Transform3D(Basis(lado, eje, arriba), a.lerp(b, 0.5))
	if _mata != null:
		_mata.visible = _fuego < 0.0
		_mata.global_position = a + Vector3.UP * 0.09
		_mata.scale = Vector3.ONE * (0.02 + smoothstep(0.08, 0.67, t) * (1.0 + 0.045 * sin(t * 3.2 + _giro)))
	var final := destino._jefe_elem.fase == 3
	cura = _fuego < 0.0 and _crece >= 1.0 and not final and destino.health < destino._limite_cura_elemental() and origen is Enredadera3D and origen.fase == Enredadera3D.Fase.VIVA
	_corteza.set_shader_parameter("savia", fmod(t * 0.84 + _giro, 1.48) - 0.2 if cura else -1.0)
	_corteza.set_shader_parameter("carbon", 1.0 if final else 0.0)
	_corteza.set_shader_parameter("brote", _crece)
	_corteza.set_shader_parameter("fuego", _fuego)
	if _aro == null:
		return
	_aro.visible = _crece < 1.0 and _crece > 0.02
	if _aro.visible:
		_aro.global_position = a
		_aro.rotation.y = _giro+_crece*0.42
		_aro.material_override.set_shader_parameter("trazo",smoothstep(0.0,0.41,_crece))
		_aro.material_override.set_shader_parameter("pulso",smoothstep(0.69,0.98,_crece))


func prender() -> void:
	set_process(false)
	_crece = 1.0
	avanzar_fuego(0.0)


func avanzar_fuego(k: float) -> void:
	_fuego = k
	actualizar(0.0)


func _process(delta: float) -> void:
	actualizar(delta)

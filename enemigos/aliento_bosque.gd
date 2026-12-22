extends Node3D
## Abanico y hojas del Aliento del bosque. El eje +Z sigue la dirección
## fijada al inicio. El reloj del combate también gobierna los efectos.
const RADIO := 7.5
const ANGULO := 0.53
const CANTIDAD := 72
var _cintas := preload("res://enemigos/trazos_xiganton.gd").new()
var _hojas := MultiMesh.new()
var _aviso: MeshInstance3D
var _mat: ShaderMaterial
static var _shader_aviso_cache: Shader = null


## El shader del abanico de aviso, uno solo para todos los alientos (22/12/2026; también lo estrena el calentador de shaders).
static func shader_aviso() -> Shader:
	if _shader_aviso_cache == null:
		_shader_aviso_cache = Shader.new()
		_shader_aviso_cache.code = """shader_type spatial;
		render_mode unshaded, cull_disabled, depth_draw_never;
		uniform float carga;
		uniform float onda;
		uniform float radio;
		uniform float angulo;
		varying vec2 plano;
		void vertex(){ plano = VERTEX.xz; }
		void fragment(){
			float r = length(plano)/radio;
			float borde = min(1.0-r, r*(angulo-abs(atan(plano.x,max(0.001,plano.y)))));
			float linea = 1.0-smoothstep(0.005,0.015,borde);
			float ola = 1.0-smoothstep(0.0,0.082,abs(onda-r));
			float anillos = pow(0.5+0.5*cos(30.0*r+25.0*carga),9.0);
			vec3 tono = mix(vec3(0.38,0.84,0.27),vec3(0.19,1.0,0.75),smoothstep(0.58,1.0,carga));
			ALBEDO = tono + vec3(0.46,0.76,0.35)*ola;
			ALPHA = (0.06+0.54*linea+0.10*anillos+0.36*ola)*(1.0-smoothstep(1.0,1.33,onda));
		}"""
	return _shader_aviso_cache


func preparar(frente: Vector3) -> void:
	rotation.y = atan2(frente.x, frente.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := lerpf(-ANGULO, ANGULO, i / 48.0)
		var b := lerpf(-ANGULO, ANGULO, (i + 1) / 48.0)
		for p in [Vector3.ZERO, Vector3(sin(a),0,cos(a)), Vector3(sin(b),0,cos(b))]:
			st.add_vertex(p * RADIO)
	_aviso = MeshInstance3D.new()
	_aviso.mesh = st.commit()
	_aviso.position.y = 0.16
	_aviso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = shader_aviso()                  # 22/12/2026: un Shader compartido y un material por ataque (antes un Shader nuevo en cada aliento)
	_mat.set_shader_parameter("radio", RADIO)
	_mat.set_shader_parameter("angulo", ANGULO)
	_aviso.material_override = _mat
	add_child(_aviso)
	add_child(_cintas)
	# Una hoja plegada con nervio central. Todas viajan en el mismo lote.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for paso in 8:
			for vertice in [Vector2(0,0), Vector2(0,1), Vector2(1,0), Vector2(1,0), Vector2(0,1), Vector2(1,1)]:
				var u: float = (float(paso) + vertice.x) / 8.0
				var ancho := sin(PI*u)
				var x: float = 0.078 * s * vertice.y * ancho
				var y: float = (0.042 - 0.032 * vertice.y) * ancho + 0.04*u*u
				st.set_color(Color(1.0,1.0,0.65) if vertice.y == 0 else Color(0.44,0.63,0.21))
				st.add_vertex(Vector3(x, y, -0.17 + u * 0.36))
	_hojas.transform_format = MultiMesh.TRANSFORM_3D
	_hojas.use_colors = true
	_hojas.mesh = st.commit()
	_hojas.instance_count = CANTIDAD
	for i in CANTIDAD:
		_hojas.set_instance_color(i, Color(1.0,0.65,0.22) if i % 3 == 0 else Color(0.64,1.0,0.65))
	var lote := MultiMeshInstance3D.new()
	lote.multimesh = _hojas
	lote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	lote.material_override = m
	add_child(lote)


func mover(pecho: Vector3, carga: float, onda: float) -> void:
	visible = onda < 1.33
	if not visible:
		return
	_mat.set_shader_parameter("carga", carga)
	_mat.set_shader_parameter("onda", onda)
	var origen := to_local(pecho)
	_cintas.viento(origen,carga,onda,RADIO,ANGULO)
	for i in CANTIDAD:
		var fase := fmod(i * 0.618034, 1.0)
		var a := sin(i * 13.42) * ANGULO
		var fin := Vector3(sin(a) * RADIO, 0.18 + 0.72 * fase, cos(a) * RADIO)
		var k := 1.0 - fmod(fase + carga * (1.3 + carga * 0.6), 1.0)
		var giro := 6.0 * k + i * 2.4
		var escala := smoothstep(0.0, 0.12, carga) * sin(PI * k)
		if onda >= 0.0:
			k = clampf(onda * (0.72 + 0.28 * fase), 0.0, 1.0)
			escala = (1.0 - smoothstep(0.85, 1.32, onda)) * 1.25
		var p := origen.lerp(fin, k)
		p += Vector3(sin(giro), cos(giro), 0.0) * sin(PI * k) * 0.52
		var base := Basis(Vector3.UP, a + 0.65 * sin(giro)).rotated(Vector3.FORWARD, giro)
		_hojas.set_instance_transform(i, Transform3D(base.scaled(Vector3.ONE * maxf(0.001, escala * (0.50 + fase * 0.58))), p))


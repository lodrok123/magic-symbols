extends MeshInstance3D
## Cintas en el espacio del ataque. Una sola superficie para todos los trazos.
## El reloj y la dirección vienen del ataque, también en pausa e interrupción.
var _trazos := ImmediateMesh.new()
static var _luz: ShaderMaterial


func _init() -> void:
	mesh = _trazos
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _luz == null:
		_luz = ShaderMaterial.new()
		_luz.shader = Shader.new()
		_luz.shader.code = """shader_type spatial;
		render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
		void fragment(){
			float filo = max(0.0,1.0-abs(UV.y));
			ALBEDO = COLOR.rgb*(0.42+1.6*pow(filo,5.0));
			ALPHA = COLOR.a*filo;
		}"""
	material_override = _luz


func _abrir() -> void:
	_trazos.clear_surfaces()
	_trazos.surface_begin(Mesh.PRIMITIVE_TRIANGLES)


func _tramo(a: Vector3, b: Vector3, u: Vector3, v: Vector3, tono: Color) -> void:
	_trazos.surface_set_color(tono)
	for i: int in [0,1,2,2,1,3]:
		var signo := 1.0 if i%2 else -1.0
		_trazos.surface_set_uv(Vector2(0,signo))
		_trazos.surface_add_vertex(a+u*signo if i<2 else b+v*signo)


func viento(origen: Vector3, carga: float, onda: float, radio: float, angulo: float) -> void:
	var sale := onda >= 0.0
	visible = onda < 1.31
	if not visible:
		return
	_abrir()
	var fuerza := (1.0-smoothstep(0.92,1.31,onda)) if sale else smoothstep(0.0,0.2,carga)
	var menta := Color(0.26,1.0,0.72,0.54*fuerza)
	var frente := minf(1.0,onda)
	for j in (11 if sale else 6):
		var previo := Vector3.ZERO
		var ancho := Vector3.ZERO
		var lado := j/(5.0 if sale else 2.5)-1.0
		var a := angulo*lado
		var fin := Vector3(sin(a)*radio,0.3,cos(a)*radio)
		for i in 25:
			var u := i/24.0
			var k := u*frente if sale else u
			var giro := 5.2*k + 1.65*j + 12.0*carga - 8.0*maxf(0.0,onda)
			var p := origen.lerp(fin,k)
			var curva := Vector3(cos(giro),sin(giro),0.0)
			var cinta := Vector3.RIGHT
			var grosor := 0.0
			if sale:
				p += curva*sin(PI*k)*0.31
				grosor = (0.26+1.25*k)*(0.7+0.24*sin(giro))*sin(PI*u)
			else:
				p += curva*(0.46+0.31*sin(PI*k))*(1.0-smoothstep(0.63,1.0,k))
				cinta = (Vector3.RIGHT+Vector3.UP*cos(giro)).normalized()
				grosor = (0.095+0.135*carga)*sin(PI*u)*(0.78+0.22*sin(16.0*k+23.0*carga+j))
			var v := cinta*grosor
			if i>0:
				_tramo(previo,p,ancho,v,menta)
			previo = p
			ancho = v
	# Labio de la ráfaga o remolino en torno al núcleo expuesto.
	for j in 2:
		var previo := Vector3.ZERO
		var ancho := Vector3.ZERO
		for i in 41:
			var u := i/40.0
			var a := lerpf(-angulo,angulo,u) if sale else PI*(1.55*u+j)+carga*16.0
			var dir := Vector3(sin(a),0,cos(a)) if sale else Vector3(cos(a),sin(a),0)
			var p := dir*(radio*frente-0.18*j)+Vector3.UP*(0.3+0.16*sin(u*9+j))
			if not sale:
				p = origen+dir*(0.53+0.55*u)+Vector3.FORWARD*(0.35*u)
			var v := dir*(0.095+0.075*j)*sin(PI*u)
			if i>0:
				_tramo(previo,p,ancho,v,Color(0.65,1,0.74,0.82*fuerza))
			previo = p
			ancho = v
	_trazos.surface_end()


func barrer(t: float, radio: float, angulo: float) -> void:
	visible = t > 0.0 and t < 1.68
	if not visible:
		return
	_abrir()
	for j in 6:
		var previo := Vector3.ZERO
		var ancho := Vector3.ZERO
		for i in 37:
			var u := i/36.0
			var k := lerpf(maxf(0,t-0.78),minf(t,1.0),u)
			var a := lerpf(angulo,-angulo,k)
			var dir := Vector3(sin(a),0,cos(a))
			var p := dir*(radio-0.17-j*0.35+0.09*sin(8*k+j))+Vector3.UP*(0.42+0.13*sin(j+6*k)+0.06*j)
			var v := (dir+Vector3.UP*0.38)*(0.64 if j==0 else 0.35+0.12*cos(j+u*5))*sin(PI*u)
			if i>0:
				_tramo(previo,p,ancho,v,Color(1.0,0.37+0.29*u,0.045, (0.19+u)*(1.0-smoothstep(1.0,1.68,t))))
			previo = p
			ancho = v
	_trazos.surface_end()


## La grieta va de los nudillos al punto reservado. Se ramifica antes
## de que la madera alcance cada tramo y se desvanece al abrirse el brote.
func fisura(inicio: Vector3, k: float) -> void:
	visible = k > 0.0 and k < 1.0
	if not visible:
		return
	_abrir()
	var origen := to_local(inicio)+Vector3.UP*0.14
	var lado := origen.cross(Vector3.UP).normalized()
	var color := Color(0.52,1,0.025,1.0-smoothstep(0.48,1.0,k))
	var previo := origen
	for i in range(1,15):
		var u := minf(i/14.0,k*1.14)
		var p := origen.lerp(Vector3.UP*0.14,u) + lado*0.13*sin(36.0*u)
		var v := lado*(0.21-0.09*u)
		_tramo(previo,p,v,v,color)
		if i%4==0:
			var rama := lado*(0.58 if i==8 else -0.5)
			var punta := p + rama - origen.normalized()*0.32
			var eje := (punta-p).cross(Vector3.UP)*0.17
			_tramo(p,punta,eje,Vector3.ZERO,color)
		previo = p
		if u>=k*1.14:
			break
	_trazos.surface_end()


## El remolino recoge la punta del tirante y acompaña la salida de la vid.
func brotar() -> void:
	var tw := create_tween()
	tw.tween_method(_espiral,0.0,1.0,0.53)
	tw.tween_callback(queue_free)


func _espiral(k: float) -> void:
	_abrir()
	for n in 3:
		var previo := Vector3.ZERO
		var ancho := Vector3.ZERO
		for i in 23:
			var u := i/22.0
			var h := u*(1.0-pow(1.0-k,3.0))
			var a := n*TAU/3.0+h*4.8+k*2.4
			var radial := Vector3(cos(a),0,sin(a))
			var p := radial*(0.78-0.44*h)+Vector3.UP*(0.09+1.23*h)
			var v := radial*0.15*sin(PI*u)
			if i>0:
				_tramo(previo,p,ancho,v,Color(0.57,1.0,0.032,1.0-smoothstep(0.19,0.96,k)))
			previo = p
			ancho = v
	_trazos.surface_end()


## Ráfaga breve de astillas o de hojas; queda en el punto de contacto.
static func saltar(en: Node3D, punto: Vector3, hojas: bool = false) -> void:
	var nube := CPUParticles3D.new()
	nube.emitting = false
	nube.one_shot = true
	nube.amount = 18 if hojas else 26
	nube.lifetime = 0.68
	nube.explosiveness = 0.94
	nube.direction = Vector3.UP
	nube.spread = 78.0
	nube.initial_velocity_min = 1.7
	nube.initial_velocity_max = 4.4
	nube.gravity = Vector3(0,-5 if hojas else -11,0)
	nube.particle_flag_align_y = true
	nube.angle_min = -170.0
	nube.angle_max = 170.0
	nube.angular_velocity_min = -510.0
	nube.angular_velocity_max = 510.0
	nube.scale_amount_min = 0.44
	var pieza: PrimitiveMesh
	if hojas:
		var hoja := SphereMesh.new()
		hoja.radius = 0.072
		hoja.height = 0.38
		hoja.radial_segments = 8
		hoja.rings = 4
		pieza = hoja
	else:
		var astilla := CylinderMesh.new()
		astilla.top_radius = 0.012
		astilla.bottom_radius = 0.058
		astilla.height = 0.41
		astilla.radial_segments = 5
		pieza = astilla
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8,1,0.17) if hojas else Color(0.94,0.54,0.18)
	m.emission_enabled = true
	m.emission = m.albedo_color*0.42
	pieza.material = m
	nube.mesh = pieza
	en.add_child(nube)
	nube.global_position = punto
	nube.finished.connect(nube.queue_free)
	nube.emitting = true

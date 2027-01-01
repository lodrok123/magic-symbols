extends Node3D
## La piedra en vuelo sustituye temporalmente al engarce hasta la entrega del botín.
const Joyas = preload("res://jugador/engarces.gd")
const ENCAJE := 3.28
const FIN := 5.12
var edad := 0.0
var indice: int
var tono: Color
var origen: Vector3
var cam: Camera3D
var inicial: Transform3D
var alto: float
var offsets: Vector2
var pose
var joyas
var hueco: Node3D
var gema: MeshInstance3D
var luz := OmniLight3D.new()
var chispas: Array[MeshInstance3D] = []
var aros: Array[MeshInstance3D] = []
var encajada := false
var siguiendo := false

func iniciar(pj: Pj3D, lente: Camera3D, desde: Vector3, id: int) -> bool:
	var pieza := pj.pieza_equipo(Equipo3D.BRAZAL_ID) as Node3D
	var sk: Node = pieza
	while sk != null and not sk is Skeleton3D:
		sk = sk.get_parent()
	if sk == null:
		return false
	pose = load("res://presentacion/ui/equipo_inventario.gd").Inspeccion.new()
	pose.pieza = pieza
	pose.detalle = 1.0
	pose.influence = 0.0
	sk.add_child(pose)
	if not pose.preparar():
		pose.queue_free()
		return false
	joyas = Joyas.montar(pieza)
	joyas._actualizar_huecos()
	hueco = joyas.get_child(id)
	indice = id
	tono = Joyas.COLORES[id]
	origen = desde
	cam = lente
	inicial = cam.global_transform
	alto = cam.size
	offsets = Vector2(cam.h_offset,cam.v_offset)
	var talla := CylinderMesh.new()
	talla.radial_segments = 8
	talla.rings = 0
	talla.top_radius = 0.51
	talla.bottom_radius = 1.0
	talla.height = 0.85
	talla.cap_bottom = true
	gema = _pieza(talla,tono,0.72)
	var punta := CylinderMesh.new()
	punta.radial_segments = 8
	punta.rings = 0
	punta.top_radius = 1.0
	punta.bottom_radius = 0.015
	punta.height = 1.05
	var culata := _pieza(punta,tono.darkened(0.35),0.52)
	culata.reparent(gema,false)
	culata.position.y = -0.95
	add_child(luz)
	luz.light_color = tono
	for i in 35:
		var bola := SphereMesh.new()
		bola.radial_segments = 8
		bola.rings = 4
		bola.radius = 1.0
		bola.height = 2.0
		var m := _pieza(bola,tono.lerp(Color.WHITE,0.48 if i%3==0 else 0.05),1.9 if id!=2 else 0.62)
		if id==1:
			var mat := m.material_override as StandardMaterial3D
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.42
			mat.emission_energy_multiplier = 0.35
			mat.rim_enabled = true
			mat.rim = 1.0
		if id==2:
			if i==0:
				var humo := ShaderMaterial.new()
				humo.shader = Shader.new()
				humo.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment(){
	vec2 p = UV*2.0-1.0;
	float radio = length(p);
	float a = atan(p.y,p.x)+radio*3.0-TIME*1.6;
	float nube = 1.0-smoothstep(0.0,1.0,radio*(1.0+0.13*sin(3.0*a)+0.085*cos(5.0*a+TIME)));
	ALBEDO = mix(vec3(0.24,0.043,0.53),vec3(0.73,0.44,1.0),nube);
	ALPHA = nube*0.52;
}
"""
				m.material_override = humo
				var plano := QuadMesh.new()
				plano.size = Vector2(2,2)
				m.mesh = plano
			else:
				m.mesh = chispas[0].mesh
				m.material_override = chispas[0].material_override
		chispas.append(m)
	for i in 3:
		var anillo := TorusMesh.new()
		anillo.inner_radius = 0.965
		anillo.outer_radius = 1.0
		aros.append(_pieza(anillo,tono.lightened(0.35),1.4))
	siguiendo = true
	sk.skeleton_updated.connect(_situar)
	Sfx.play_ui(Joyas.SONIDOS[id],-7.0,Joyas.TONOS[id]*0.79)
	_situar()
	return true

func _pieza(malla: Mesh, color: Color, energia: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.28
	mat.roughness = 0.16
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energia
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func avanzar(dt: float) -> bool:
	if not is_instance_valid(hueco) or not is_instance_valid(cam):
		limpiar()
		return true
	edad += dt
	pose.fase = edad
	pose.influence = smoothstep(0.3,1.3,edad)*(1.0-smoothstep(4.28,FIN,edad))
	if edad>=ENCAJE and not encajada:
		encajada = true
		Joyas.sonar(indice)
		Sfx.play_ui("ui_tick",-5.0,0.83)
	if edad>=FIN:
		siguiendo = false
		pose.queue_free()
		cam.global_transform = inicial
		cam.size = alto
		cam.h_offset = offsets.x
		cam.v_offset = offsets.y
		luz.visible = false
		for m in chispas+aros:
			m.visible = false
		gema.reparent(hueco,false)
		gema.transform = Transform3D(Basis(Vector3.RIGHT,PI/2).scaled(Vector3.ONE*0.0058),Vector3(0,0,0.004))
		return true
	_situar()
	return false

func _situar() -> void:
	if not siguiendo or not is_instance_valid(hueco) or not is_instance_valid(cam):
		return
	var t := edad
	var ancla := hueco.global_transform
	var b := joyas.global_basis.orthonormalized() as Basis
	var unidad := ancla.basis.x.length()
	var normal := ancla.basis.z.normalized()
	var arriba := Vector3.UP
	var frente := b.z.rotated(b.y,(1.5-indice)*0.18)
	if indice==2:
		frente = b.z.rotated(b.y,lerpf(0.27,-0.09,smoothstep(2.68,3.18,t)))
	var vista := Basis.looking_at(-frente,arriba)
	var subir := smoothstep(0.0,0.92,t)
	var ir := smoothstep(1.02,2.95,t)
	var caer := smoothstep(2.84,ENCAJE,t)
	var salir := smoothstep(4.1,FIN,t)
	var destino := ancla.origin+normal*unidad*0.004
	var cima := origen+Vector3.UP*(1.12*subir+0.048*sin(5*t))
	var radio := lerpf(0.132,unidad*0.015,smoothstep(1.04,2.83,t))
	radio = lerpf(radio,unidad*0.0058,caer)
	var p := cima.lerp(destino+normal*unidad*0.09,ir)
	var arco := sin(PI*ir)
	p += Vector3.UP*arco*0.32
	match indice:
		0: p += Vector3.UP*0.14*arco*absf(sin(t*7))
		1: p += Vector3.UP*0.20*arco*sin(8*t)
		2: p += (vista.x*cos(8*t)+vista.y*sin(8*t))*0.19*arco
		3: p += vista.x*0.20*arco*sin(5*t)
	p = p.lerp(destino,caer)
	var giro := Basis(Vector3.UP,t*3.4)*Basis(Vector3.RIGHT,0.52)
	gema.global_transform = Transform3D(giro.slerp(ancla.basis.orthonormalized()*Basis(Vector3.RIGHT,PI/2),smoothstep(2.35,ENCAJE,t)).scaled(Vector3.ONE*radio*maxf(0.01,subir)),p)
	var acercar := smoothstep(0.0,0.94,t)
	var macro := smoothstep(1.32,3.04,t)
	var encuadre := p.lerp(joyas.global_position+b.y*unidad*0.008,0.79*smoothstep(2.69,3.18,t))
	# Órbita alrededor de la piedra. Interpolar dos posiciones de cámara
	# alejadas cruzaría la roca que hay detrás del personaje.
	var peso := acercar*(1.0-salir)
	var orbita := smoothstep(0.52,2.68,t)*(1.0-salir)
	var z0 := inicial.basis.z.normalized()
	var azimut := lerp_angle(atan2(z0.x,z0.z),atan2(frente.x,frente.z),orbita)
	var altura := lerpf(asin(z0.y),asin(clampf(frente.y,-1.0,1.0)),orbita)
	altura += (0.50 if indice==2 else 0.26)*sin(PI*orbita)
	var eje := Vector3(sin(azimut)*cos(altura),sin(altura),cos(azimut)*cos(altura))
	var orientacion := Basis.looking_at(-eje,Vector3.UP)
	orientacion = orientacion.slerp(vista,smoothstep(0.74,1.0,orbita))
	var fondo := maxf(0.2,z0.dot(inicial.origin-origen))
	var foco := (inicial.origin-z0*fondo).lerp(encuadre,peso)
	var distancia := lerpf(fondo,lerpf(1.05,0.245*unidad,macro),smoothstep(0.0,0.48,t)*(1.0-smoothstep(4.79,FIN,t)))
	cam.global_transform = Transform3D(orientacion,foco+orientacion.z*distancia)
	cam.size = exp(lerpf(log(alto),lerpf(log(2.48),log(unidad*0.158),macro),peso))
	cam.h_offset = offsets.x*(1.0-peso)
	cam.v_offset = offsets.y*(1.0-peso)
	luz.global_position = p+frente*radio*2.0
	luz.omni_range = radio*8.0
	luz.light_energy = (0.18+0.04*sin(t*9)+0.4*exp(-absf(t-ENCAJE)*9))*subir*(1.0-salir)*(1.0-0.96*smoothstep(2.55,3.8,t))
	_particulas(t,p,vista,radio,subir*(1.0-salir))

func _particulas(t: float,p: Vector3,v: Basis,r: float,k: float) -> void:
	for i in chispas.size():
		var m := chispas[i]
		var f := fposmod(t*(0.68+0.13*(i%6))+i*0.618,1.0)
		var a := i*2.4+t
		var dir := Vector3(cos(a),sin(a),sin(i*1.72))
		var d := dir*(1.2+f)
		var s := Vector3.ONE*0.065
		match indice:
			0:
				d.y += f*3.2
				s.y *= 2.8
			1:
				d.y += f*1.6
				s *= 2.3+f*3.1
			2:
				a = i*PI+t*5+f*5
				d = Vector3(sin(a),f*3.6-1.6,cos(a))*(1.1+f)
				s *= 8.0+f*12.0
			3:
				d.y -= f*3.0
				s.y *= 2.1
		d += dir*3.0*smoothstep(ENCAJE,ENCAJE+0.38,t)
		m.global_transform = Transform3D(v.scaled_local(s*r*maxf(0.001,k*sin(PI*f))),p+v*d*r)
	for i in 3:
		var an := aros[i]
		var u := (t-ENCAJE-i*0.105)/0.64
		if indice==3 and t<ENCAJE:
			u = fposmod(t*1.25+i/3.0,1.0)
		an.visible = u>0 and u<1
		if an.visible:
			var rot := v*Basis(Vector3.RIGHT,PI/2 if t>=ENCAJE else 0.33)
			an.global_transform = Transform3D(rot.scaled(Vector3.ONE*r*(1.0+4.0*u)),p-v.y*r*(u*1.7 if t<ENCAJE else 0.0))
			var mat := an.material_override as StandardMaterial3D
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 1.0-u

func limpiar() -> void:
	siguiendo = false
	if is_instance_valid(pose):
		pose.queue_free()
	if is_instance_valid(gema):
		gema.queue_free()
	queue_free()


extends Area3D
## La marca permanece en el destino. Solo el fruto se desplaza en vuelo.
## No bloquea el paso ni cura hasta que se sustituye por la enredadera.
signal quemada
const GERMINACION := 3.6
const AVISO_FINAL := 0.8
var plantada := false
var resuelta := false
var frente: Vector3
var cantidad: int
var progreso := 0.0
var _brote: Node3D
var _partida := Vector3.ZERO
var _lanzada := false
var _arco: MultiMeshInstance3D
var _fruto: MeshInstance3D
var _marca: MeshInstance3D
var _reloj: ShaderMaterial
var _piel: ShaderMaterial
static var _shader_marca: Shader
static var _shader_fruto: Shader

const MARCA := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float avance = 0.0;
uniform float vuelo = 1.0;
uniform float aviso = 0.0;
void fragment(){
	vec2 p = (UV-vec2(0.5))*2.0;
	float r = length(p);
	float a = atan(p.x,-p.y);
	float sector = fract(a/6.2831853+1.0);
	float aa = max(fwidth(r),0.007);
	float borde = 1.0-smoothstep(0.09,0.09+aa,abs(r-0.77));
	float centro = 1.0-smoothstep(0.40,0.68,r);
	float marcas = smoothstep(0.85,0.99,cos(4.0*a)) * (1.0-smoothstep(0.032,0.032+aa,abs(r-0.93)));
	float lleno = 1.0-smoothstep(avance-0.002,avance+0.002,sector);
	vec3 brote = mix(vec3(0.50,1.0,0.10),vec3(1.50,0.20,0.012),aviso);
	vec3 aro = mix(vec3(0.035,0.060,0.021),brote,lleno);
	if(vuelo>0.0){
		aro = mix(vec3(0.56,1.12,0.04),vec3(0.91,1.23,0.32),step(0.58,cos(12.0*a)));
	}
	float filo = 1.0-smoothstep(0.012,0.012+aa,abs(r-0.865));
	filo += aviso*(1.0-smoothstep(0.018,0.018+aa,abs(r-0.59)));
	vec3 luz = mix(vec3(1.0,0.84,0.42),brote,1.0-vuelo);
	ALBEDO = aro*borde + luz*(filo*0.75+marcas) + vec3(0.045,0.025,0.002)*centro;
	ALPHA = clamp(borde*0.93 + marcas + filo*0.89 + centro*0.42,0.0,1.0);
}
"""
const FRUTO := """
shader_type spatial;
uniform float germen = 0.0;
uniform float quemado = 0.0;
void vertex(){
	float t = VERTEX.y/0.82+0.5;
	VERTEX.xz *= (0.74+0.52*t) * (1.0+0.06*cos(atan(VERTEX.x,VERTEX.z)*7.0));
}
void fragment(){
	float v = UV.y;
	float canal = 0.5+0.5*cos(43.9823*UV.x+2.5*v);
	float grieta = smoothstep(0.82-0.23*germen,0.99,canal);
	vec3 piel = mix(vec3(0.21,0.052,0.005),vec3(0.94,0.46,0.044),sin(3.14159*v));
	vec3 savia = mix(vec3(1.45,0.68,0.08),vec3(0.76,1.25,0.12),germen);
	ALBEDO = mix(piel,vec3(0.065,0.016,0.002),quemado);
	EMISSION = mix(piel*0.45 + savia*grieta,vec3(2.6,0.24,0.008)*(0.4+grieta),quemado);
	float capuchon = 1.0-smoothstep(0.355,0.376,v+0.018*cos(UV.x*62.832));
	float escama = sin(UV.x*56.55+v*46.0)*sin(UV.x*56.55-v*46.0);
	ALBEDO = mix(ALBEDO,vec3(0.29,0.112,0.027)*(1.0+escama*0.52),capuchon);
	EMISSION *= 1.0-0.92*capuchon;
	EMISSION += vec3(1.28,0.40,0.018)*smoothstep(0.43,0.94,v)*(1.0-germen);
	ROUGHNESS = 0.62;
}
"""


func preparar(direccion: Vector3, n: int) -> void:
	frente = direccion
	cantidad = n
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	var cs := CollisionShape3D.new()
	var cuerpo := CylinderShape3D.new()
	cuerpo.radius = 0.68
	cuerpo.height = 1.32
	cs.shape = cuerpo
	cs.position.y = 0.66
	add_child(cs)
	if _shader_marca == null:
		_shader_marca = Shader.new()
		_shader_marca.code = MARCA
		_shader_fruto = Shader.new()
		_shader_fruto.code = FRUTO
	_marca = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * 2.08
	_marca.mesh = plano
	_marca.position.y = 0.17
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reloj = ShaderMaterial.new()
	_reloj.shader = _shader_marca
	_marca.material_override = _reloj
	add_child(_marca)
	_fruto = MeshInstance3D.new()
	var fruto := SphereMesh.new()
	fruto.radius = 0.31
	fruto.height = 0.82
	_fruto.mesh = fruto
	_piel = ShaderMaterial.new()
	_piel.shader = _shader_fruto
	_fruto.material_override = _piel
	_fruto.visible = false
	add_child(_fruto)
	var tallo := CylinderMesh.new()
	tallo.top_radius = 0.022
	tallo.bottom_radius = 0.04
	tallo.height = 0.15
	tallo.radial_segments = 8
	var ramita := MeshInstance3D.new()
	ramita.mesh = tallo
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.48,0.26,0.075)
	ramita.material_override = madera
	ramita.position.y = 0.46
	ramita.rotation.z = 0.28
	_fruto.add_child(ramita)
	var halo := OmniLight3D.new()
	halo.light_color = Color(1.0,0.54,0.09)
	halo.light_energy = 0.86
	halo.omni_range = 1.45
	_fruto.add_child(halo)
	_preparar_brote()


func _preparar_brote() -> void:
	_brote = Node3D.new()
	_fruto.add_child(_brote)
	_brote.position.y = 0.34
	_brote.visible = false
	var verde := StandardMaterial3D.new()
	verde.albedo_color = Color(0.42,0.78,0.07)
	verde.emission_enabled = true
	verde.emission = Color(0.36,0.7,0.06)
	var punta := Vector3.ZERO
	for i in 6:
		var direccion := Vector3(0.085*cos(i*1.14),0.123,0.05*sin(i*1.14))
		var tallito := CylinderMesh.new()
		tallito.top_radius = 0.052-0.005*i
		tallito.bottom_radius = tallito.top_radius+0.006
		tallito.height = direccion.length()+0.03
		tallito.radial_segments = 8
		var tramo := MeshInstance3D.new()
		tramo.mesh = tallito
		tramo.material_override = verde
		_brote.add_child(tramo)
		tramo.position = punta+0.5*direccion
		tramo.quaternion = Quaternion(Vector3.UP,direccion.normalized())
		punta += direccion
		if i in [2,4,5]:
			var hoja := MeshInstance3D.new()
			var limbo := SphereMesh.new()
			limbo.radius = 0.092
			limbo.height = 0.42
			limbo.radial_segments = 10
			limbo.rings = 6
			hoja.mesh = limbo
			hoja.material_override = verde
			_brote.add_child(hoja)
			hoja.rotation.z = 1.12 if i==2 else (-0.89 if i==4 else 0.28)
			hoja.position = punta+hoja.basis.y*0.17
			hoja.scale.z = 0.34


func _trayectoria(k: float) -> Vector3:
	return _partida.lerp(global_position+Vector3.UP*0.42,k)+Vector3.UP*(6.4*k*(1.0-k))


func _dibujar_arco() -> void:
	var punto := SphereMesh.new()
	punto.radius = 0.037
	punto.height = 0.074
	punto.radial_segments = 8
	punto.rings = 4
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color(1.0,0.85,0.31)
	punto.material = luz
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.mesh = punto
	lote.instance_count = 22
	for i in lote.instance_count:
		lote.set_instance_transform(i,Transform3D(Basis.IDENTITY,to_local(_trayectoria(1.0-i/22.0))))
	_arco = MultiMeshInstance3D.new()
	_arco.multimesh = lote
	_arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arco)


func volar(origen: Vector3, k: float, carga: float = 1.0) -> void:
	if not _lanzada:
		_partida = origen
		if k>0.0:
			_lanzada = true
			_dibujar_arco()
	if _lanzada:
		_arco.multimesh.visible_instance_count = ceili((1.0-k)*22.0)
	_fruto.visible = carga > 0.0
	_fruto.global_position = _trayectoria(k)
	_fruto.rotation.z = k*TAU
	_fruto.scale = Vector3.ONE * maxf(0.001,carga*(0.85+0.15*k))
	_marca.scale = Vector3.ONE * (1.25-0.25*k)


func plantar() -> void:
	plantada = true
	if is_instance_valid(_arco):
		_arco.queue_free()
	collision_layer = Lanzador3D.CAPA_REACTIVO
	_reloj.set_shader_parameter("vuelo",0.0)
	Sensacion3D.polvo(get_parent(),global_position,0.42)
	Sfx3D.play(self,"elemental_enredadera_brote",-8.0)


func avanzar(delta: float) -> bool:
	if resuelta or not plantada:
		return false
	progreso = minf(1.0,progreso + delta/GERMINACION)
	var final := smoothstep(1.0-AVISO_FINAL/GERMINACION,1.0-0.45/GERMINACION,progreso)
	var pulso := sin(progreso*TAU*12.0)*final
	_reloj.set_shader_parameter("avance",progreso)
	_reloj.set_shader_parameter("aviso",final)
	_brote.visible = final > 0.01
	_brote.scale = Vector3.ONE*maxf(0.001,smoothstep(0.76,1.0,progreso))
	_marca.scale = Vector3.ONE*(1.0+0.07*pulso)
	_piel.set_shader_parameter("germen",progreso)
	_fruto.scale = Vector3.ONE*(1.0+0.21*progreso+0.085*pulso)
	_fruto.position.y = 0.42*_fruto.scale.y
	if progreso < 0.99999:
		return false
	retirar()
	return true


func retirar() -> void:
	resuelta = true
	collision_layer = 0
	_marca.hide()
	_brote.hide()


func nivel_altura() -> int:
	return 1


func spell_reacts(_runa: RuneData, _dir: Vector3 = Vector3.ZERO, h: Hechizo = null) -> bool:
	return plantada and not resuelta and h != null and h.elemento == "fuego" and (h.haz or (h.proyectil and int(h.glifos.get("flecha",0)) > 0))


func on_spell_hit(runa: RuneData, dir: Vector3 = Vector3.ZERO, h: Hechizo = null) -> void:
	if not spell_reacts(runa,dir,h):
		return
	retirar()
	_piel.set_shader_parameter("quemado",1.0)
	var tw := create_tween()
	tw.tween_property(_fruto,"scale",Vector3.ONE*1.35,0.08)
	tw.tween_property(_fruto,"scale",Vector3.ONE*0.01,0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_fruto.hide)
	Sfx.play_en(self,"fuego_impacto",global_position,0.0,-5.0)
	quemada.emit()

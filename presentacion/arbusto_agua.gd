extends Node3D
## Reacción B. Los lotes siguen compartiendo el material. El índice del ejemplar
## limita el impulso y el cambio de humedad a la mata alcanzada.
const GRUPO := &"arbustos_decorado"
const IDS := ["arbusto", "arbusto_flores", "arbusto_otono"]
const ACTIVO := &"agua_en_hojas"
var reloj := 0.0
var pie: Vector3
var golpe: Vector3
var objetivo: GeometryInstance3D
var ejemplar: int
var gotas: Array = []
var rng := RandomNumberGenerator.new()
var originales := {}

static func registrar(n: Node3D, id: String) -> void:
	if n == null or not id in IDS:
		return
	if n is MultiMeshInstance3D or n is MeshInstance3D:
		n.add_to_group(GRUPO)
	else:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.add_to_group(GRUPO)

## Consulta sin efectos para que la previsión y el disparo real coincidan.
## Solo una mata de la casilla interceptada puede absorber una bola.
static func contacto(mundo: Node3D, punto: Vector3, celdas: Array = []) -> Dictionary:
	var mejor := {}
	var distancia := INF
	for objeto in mundo.get_tree().get_nodes_in_group(GRUPO):
		if not objeto.is_visible_in_tree() or not mundo.is_ancestor_of(objeto):
			continue
		var lote := objeto as MultiMeshInstance3D
		var mm: MultiMesh = lote.multimesh if lote else null
		var malla: Mesh = mm.mesh if mm else objeto.mesh
		if malla == null or malla.get_surface_count() == 0:
			continue
		var cantidad := mm.instance_count if mm else 1
		var local := malla.get_aabb()
		for i in cantidad:
			var tr: Transform3D = objeto.global_transform
			if mm:
				tr = tr * mm.get_instance_transform(i)
			var caja := tr * local
			if caja.size.y < 0.05 or not caja.grow(0.33).has_point(punto):
				continue
			if not celdas.is_empty():
				if not celdas.has(Terreno3D.celda_de(caja.get_center())):
					continue
				if punto.y < caja.position.y + 0.10 or punto.y > caja.end.y + 0.09:
					continue
			var d := caja.get_center().distance_squared_to(punto)
			if d < distancia:
				distancia = d
				mejor = {"objeto": objeto, "indice": i, "malla": malla, "caja": caja, "tr": tr}
	return mejor

static func impacto(mundo: Node3D, punto: Vector3, blanco: Dictionary = {}) -> void:
	var datos := blanco if not blanco.is_empty() else contacto(mundo, punto)
	if datos.is_empty():
		return
	var objeto: GeometryInstance3D = datos.objeto
	var previo: Node = objeto.get_meta(ACTIVO) if objeto.has_meta(ACTIVO) else null
	if is_instance_valid(previo):
		previo.restaurar()
		previo.queue_free()
	var fx := new()
	objeto.add_child(fx)
	objeto.set_meta(ACTIVO, fx)
	fx.iniciar(objeto, datos.indice, datos.malla, datos.caja, datos.tr, punto)


func iniciar(m: GeometryInstance3D, indice: int, malla: Mesh, caja: AABB, tr: Transform3D, p: Vector3) -> void:
	objetivo = m
	ejemplar = indice
	golpe = p
	pie = caja.get_center() - Vector3.UP * caja.size.y * 0.5
	if m is MeshInstance3D:
		for i in malla.get_surface_count():
			var original: Material = m.get_active_material(i)
			if original is StandardMaterial3D and not m.material_override:
				originales[i] = m.get_surface_override_material(i)
				m.set_surface_override_material(i, Ocluso3D.convertir(original))
	objetivo.set_instance_shader_parameter("mata_pie", Vector4(pie.x,pie.y,pie.z,caja.size.y))
	rng.seed = hash(pie)
	var pts: PackedVector3Array = malla.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if not pts.is_empty():
		_crear_gotas(pts,tr,caja)
	_process(0.0)

func _process(delta: float) -> void:
	reloj += delta
	if reloj >= 8.0:
		queue_free()
		return
	objetivo.set_instance_shader_parameter("mata_impacto", Vector4(golpe.x,golpe.y,golpe.z,reloj))
	objetivo.set_instance_shader_parameter("mata_id", float(ejemplar+1))
	animar(reloj,golpe)

func _exit_tree() -> void:
	restaurar()

func restaurar() -> void:
	if is_instance_valid(objetivo) and objetivo.has_meta(ACTIVO) and objetivo.get_meta(ACTIVO) == self:
		for i in originales:
			(objetivo as MeshInstance3D).set_surface_override_material(i, originales[i])
		objetivo.set_instance_shader_parameter("mata_id", 0.0)
		objetivo.remove_meta(ACTIVO)

func _crear_gotas(pts: PackedVector3Array, tr: Transform3D, lim: AABB) -> void:
	var bola=SphereMesh.new()
	bola.radius=.5
	bola.height=1.
	bola.radial_segments=10
	bola.rings=5
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode unshaded,blend_mix;
void fragment(){
float b=pow(1.-max(0.,dot(NORMAL,VIEW)),1.6);
float s=smoothstep(.72,.96,dot(NORMAL,normalize(vec3(-.4,.62,.7))));
ALBEDO=mix(vec3(.12,.43,.48),vec3(.82,1.,.96),max(b,s));
ALPHA=.62+.37*max(b,s);
}"""
	bola.material=mat
	for i in 45:
		var v=Vector3.ZERO
		var az=rng.randf_range(-1.32,1.65)
		var aim=Vector3(sin(az),rng.randf_range(-.5,1.45),cos(az)).normalized()
		var best=-10.
		for j in 145:
			var test=tr*pts[rng.randi_range(0,pts.size()-1)]
			var val=(test-lim.get_center()).dot(aim)
			if val>best:
				v=test
				best=val
		var g=MeshInstance3D.new()
		g.mesh=bola
		add_child(g)
		g.top_level=true
		g.visible=false
		gotas.append([g,v+aim*.014,rng.randf_range(.022,.048),rng.randf_range(1.05,5.45),Vector3(rng.randf_range(-1.45,1.45),rng.randf_range(1.,2.8),rng.randf_range(-1.65,.85))])
func animar(t,p):
	for i in gotas.size():
		var a=gotas[i]
		var g=a[0]
		var v=a[1]
		var r=a[2]
		var fall=maxf(0.,t-a[3])
		if i<17:
			var k=t-.018*(i%7)
			v=p+Vector3(0,.15,-.25)+a[4]*k-Vector3.UP*4.9*k*k
			r*=smoothstep(0.,.06,k)
		else:
			r*=smoothstep(.38,.85,t)*(1.-smoothstep(4.5,5.8,t))
			v.y-=.058+4.9*fall*fall
			v.z+=.26*fall
		g.visible=r>.002 and v.y>pie.y
		if g.visible:
			g.global_position=v
			g.scale=Vector3(1.,1.24+minf(fall*5.,1.),1.)*r

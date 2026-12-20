extends Node
## C conserva el suelo y los bloqueos del nivel. Se trabaja sobre las copias
## de render (cerca y lejos comparten MultiMesh) sin tocar la fuente de solidez.
var cambios := []
var anclas := {}
var limites := {}
var luces := []
var humo := {}
var ajustados := 0
var final_ajustado := 0
var activo := false
var preparado := false
var nivel
var fila := []
var mapa := PackedStringArray()
const ZONAS := [Rect2i(5,20,14,13),Rect2i(18,25,11,12)]
const BOSQUE := Rect2i(0,0,40,92)
const DIRS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

func _borde(c:Vector2i) -> bool:
	return mapa[c.y][c.x]=="#" and (Terreno3D.bloqueada(c) or Terreno3D.letra_de(c)=="#")

func preparar(lugar,braseros:Array) -> void:
	nivel = lugar
	fila = braseros
	mapa = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/Bosque01Prototipo01.txt").split("\n")
	for b in fila:
		var luz := OmniLight3D.new()
		b.add_child(luz)
		luz.position = Vector3(0,b._num_fuente()[0]+.26,.15)
		luz.omni_range = 1.65
		luz.light_color = Color("ffad45")
		luz.light_energy = 2.4
		luz.visible = false
		luces.append(luz)
		b.llama.connect(_cambio_llama.bind(b,luz))
	get_tree().node_added.connect(_entra)
	var bosque = lugar.get_node_or_null("ArbolesPorDistancia")
	if bosque==null:
		add_child(orla)
		preparado = true
		return
	while not bosque.listo:
		await get_tree().process_frame
	var vistos := {}
	for mi in bosque.cerca:
		var mm:MultiMesh = mi.multimesh
		if vistos.has(mm):
			continue
		vistos[mm] = true
		for i in mm.instance_count:
			var antes := mm.get_instance_transform(i)
			var mundo:Transform3D = mi.global_transform*antes
			var c := Terreno3D.celda_de(mundo.origin)
			if not BOSQUE.has_point(c) or mundo.origin.y < -15.:
				continue
			var nuevo := mundo
			if _borde(c):
				anclas[c] = true
				var orilla := false
				for d in DIRS:
					if BOSQUE.has_point(c+d) and mapa[c.y+d.y][c.x+d.x]!="#":
						orilla = true
				# Alterna masas de alturas diferentes. La primera fila cierra el
				# contorno y deja libre la vertical del jugador en los corredores.
				var azar := float(posmod(71*c.x+37*c.y+13*c.x*c.y,97))/97.
				var ancho := (.82+.16*azar) if orilla else (.94+.22*azar)
				var alto := (.84+.38*azar) if orilla else (1.01+.39*azar)
				if orilla:
					var cerrado_x:bool = c.x>0 and c.x<39 and mapa[c.y][c.x-1]!="#" and mapa[c.y][c.x+1]!="#"
					var cerrado_z:bool = c.y>0 and c.y<91 and mapa[c.y-1][c.x]!="#" and mapa[c.y+1][c.x]!="#"
					if cerrado_x or cerrado_z:
						ancho = .66
						alto *= .72
				if c.y==35 and c.x in [13,15,21,23] or c.y==59 and c.x in [16,20]:
					alto = .48
					ancho = .62
				# El sillar sustituye a la primera línea de troncos del santuario.
				if (c.y==59 and c.x in [14,15,16,20,21,22]) or (c.y in [60,63] and c.x in [14,15,21,22]) or (c.y in [61,62] and c.x in [14,22]):
					ancho = .24
					alto = .13
				if c.y==28 and c.x in [22,23,24]:
					alto = .48
					ancho = .65
				if c.y in [30,31,32] and c.x in [13,15,16]:
					alto *= .72
				var eje:Vector3 = Terreno3D.centro_de(c,mundo.origin.y)
				nuevo.origin = eje.lerp(mundo.origin,.42)
				nuevo.basis = mundo.basis.scaled(Vector3(ancho,alto,ancho))
			elif mapa[c.y][c.x]!="#" and not Terreno3D.bloqueada(c):
				# Solo ejemplares puramente visuales en pleno suelo libre.
				nuevo.basis = mundo.basis.scaled(Vector3.ONE*.001)
			else:
				continue
			cambios.append([mm,i,antes,mi.global_transform.affine_inverse()*nuevo])
	for zona in [BOSQUE]:
		for x in range(zona.position.x+1,zona.end.x-1):
			for y in range(zona.position.y+1,zona.end.y-1):
				var c := Vector2i(x,y)
				if not _borde(c):
					continue
				for d in DIRS:
					if mapa[y+d.y][x+d.x]!="#" and not Terreno3D.bloqueada(c+d):
						limites[c]=true
	_preparar_orla()
	preparado = true
	print("LINDE anclas ",anclas.size()," transformaciones ",cambios.size()," bordes ",limites.size())
	aplicar(activo)

var orla := Node3D.new()
func _junto_a_paso(c:Vector2i) -> bool:
	for d in DIRS:
		var p:Vector2i = c+d
		if p.x<1 or p.x>=39 or p.y<1 or p.y>=91 or mapa[p.y][p.x] not in [".","g"]:
			continue
		if mapa[p.y-d.y][p.x-d.x]=="#" and mapa[p.y+d.y][p.x+d.x]=="#":
			return true
	return false

func _preparar_orla() -> void:
	add_child(orla)
	# Ribazo bajo solo en el lado cerrado. No se repite sobre los muretes
	# de la capilla ni en la abertura que usa la flecha.
	var formas := []
	for c in limites:
		if not (ZONAS[0].has_point(c) or ZONAS[1].has_point(c) or _junto_a_paso(c)):
			continue
		if c.x<=13 and c.y<=27:
			continue
		if c.y==28 and c.x>=21 and c.x<=25:
			continue
		var p := Terreno3D.centro_de(c,Terreno3D.y_pies(c))
		var sem := float(posmod(c.x*47+c.y*31,101))/101.
		var h:float = .29+.21*sem if anclas.has(c) else .49+.22*sem
		for k in 2:
			var tr := Transform3D(Basis(Vector3.UP,sem*3.1+k*.5),p+Vector3((k-.5)*.81,-.08,(sem-.5)*.25))
			tr.basis = tr.basis.scaled(Vector3(.73,h*(1.-k*.16),.92))
			formas.append(tr)
	var piedra := SphereMesh.new()
	piedra.radius = 1.
	piedra.height = 2.
	piedra.radial_segments = 8
	piedra.rings = 4
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = ROCA
	piedra.material = mat
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = piedra
	m.instance_count = formas.size()
	for i in formas.size():
		m.set_instance_transform(i,formas[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	orla.add_child(mi)

const ROCA := """
shader_type spatial;
varying vec3 sitio;
void vertex(){
	sitio = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y += .14*sin(sitio.x*3.7+sitio.z*4.4);
}
void fragment(){
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz;
	float r = sin(sitio.x*4.8+sitio.y)*cos(sitio.z*3.9)+.34*sin(sitio.z*18.+sitio.x*15.);
	ALBEDO = mix(vec3(.064,.061,.057),vec3(.084,.127,.039),smoothstep(.38,.57,n.y+.31*r))*(.84+.24*r);
	ROUGHNESS = .97;
}
"""

func _cambio_llama(encendida:bool,b,luz:OmniLight3D) -> void:
	luz.visible = activo and encendida
	if encendida:
		b._pintar_emision(Color(1.,.55,.25),.94 if activo else .25)

func _entra(n:Node) -> void:
	if n is MultiMeshInstance3D and n.name=="Bocanadas":
		_revisar.call_deferred(weakref(n))

func _revisar(ref:WeakRef) -> void:
	var mi = ref.get_ref()
	if not is_instance_valid(mi) or not mi.is_inside_tree():
		return
	var m = mi.material_override
	if not m is ShaderMaterial or m.shader==null:
		return
	var fin:bool = mi.get_parent().name=="HumoFinal"
	var regla:bool = m.shader.resource_path.ends_with("/humo_regla.gdshader")
	if regla and mi.get_parent() is HumoRegla and mi.get_parent().materia!=HumoRegla.Materia.HUMO:
		return
	if not fin and not regla:
		return
	var c := Terreno3D.celda_de(nivel._jugador.global_position)
	if not (ZONAS[0].has_point(c) or ZONAS[1].has_point(c)):
		return
	var suave:ShaderMaterial = m.duplicate()
	suave.set_shader_parameter("opacidad",.19 if fin else .32)
	if fin:
		suave.set_shader_parameter("umbral",.59)
		suave.set_shader_parameter("erosion",1.)
	var clave:int = mi.get_instance_id()
	humo[clave]=[ref,m,suave,fin]
	mi.tree_exiting.connect(_quitar.bind(clave),CONNECT_ONE_SHOT)
	if activo:
		mi.material_override = suave
		ajustados += 1
		if fin:
			final_ajustado += 1

func _quitar(clave:int) -> void:
	humo.erase(clave)

func aplicar(si:bool) -> void:
	activo = si
	if not preparado:
		return
	orla.visible = si
	for t in cambios:
		t[0].set_instance_transform(t[1],t[3] if si else t[2])
	for i in fila.size():
		_cambio_llama(fila[i].is_lit,fila[i],luces[i])
	for f in humo.values():
		var mi = f[0].get_ref()
		if is_instance_valid(mi):
			mi.material_override = f[2] if si else f[1]

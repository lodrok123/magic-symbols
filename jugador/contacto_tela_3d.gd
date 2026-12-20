extends Node

## El vértice ya ha pasado por el Skin. El esqueleto y la malla de Ropa3D
## comparten origen y ejes. Una cápsula por tramo y otra para el brazal.
const CONTACTO := """
uniform vec4 tela_puntos[14];
uniform bool tela_corta = false;
uniform bool inspeccion_larga = false;

vec3 tela_fuera(vec3 p, vec3 normal_tela, vec4 a, vec4 b, vec3 salida) {
	vec3 eje = b.xyz - a.xyz;
	float t = clamp(dot(p-a.xyz,eje)/max(dot(eje,eje),1e-14),0.0,1.0);
	vec3 centro = a.xyz + eje*t;
	float radio = mix(a.w,b.w,t);
	vec3 d = p-centro;
	float d2 = dot(d,d);
	if (radio<=0.0 || d2 >= radio*radio*3.24) { return p; }
	// Mantener el borde en su lado de la extremidad, incluso cuando
	// un fotograma rápido coloca el eje al otro lado de la tela.
	float axial = dot(d,salida);
	float lateral = sqrt(max(0.0,d2-axial*axial))/radio;
	float zona = (1.0-smoothstep(0.65,1.42,lateral))*smoothstep(-1.5,-0.45,axial/radio);
	float ajuste = max(0.0,radio*(1.06-0.42*lateral*lateral)-axial);
	p += salida*ajuste*zona;
	d = p-centro;
	d2 = dot(d,d);
	float distancia = sqrt(d2);
	vec3 n = distancia > radio*0.0001 ? d/distancia : normal_tela;
	// Banda de aproximación para que no se marque una arista en la tela.
	float banda = max(0.0,0.10*radio-abs(radio-distancia));
	float empuje = max(0.0,radio-distancia)+banda*banda/max(0.4*radio,1e-8);
	return p+n*empuje;
}

vec3 tela_apartar(vec3 p, vec3 n) {
	if (tela_puntos[0].w <= 0.0) { return p; }
	vec3 x = normalize(tela_puntos[0].xyz-tela_puntos[6].xyz);
	vec3 y = normalize(tela_puntos[0].xyz+tela_puntos[6].xyz-tela_puntos[3].xyz-tela_puntos[9].xyz);
	vec3 atras = normalize(cross(y,x));
	vec3 centro = (tela_puntos[3].xyz+tela_puntos[9].xyz)*0.5;
	float ancho = length(tela_puntos[3].xyz-tela_puntos[9].xyz);
	float espalda = smoothstep(0.05,0.65,dot(p-centro,atras)/max(ancho,1e-6));
	for (int pasada=0; pasada<3; pasada++) {
		vec3 anterior = p;
		for (int lado=0; lado<12; lado+=6) {
			vec3 fuera = lado==0 ? x : -x;
			vec3 falda = normalize(mix(fuera,atras,espalda));
			vec3 hombro = normalize(fuera+atras+y*(tela_corta ? 2.8 : 0.8));
			if (inspeccion_larga && lado==0) {
				// Al inspeccionar, la esclavina descansa encima del brazo.
				// Separarla antes del contacto evita el pliegue hacia el codo.
				hombro = normalize(0.45*fuera+1.6*y+0.15*atras);
				if (pasada==0) {
					vec3 b = tela_puntos[1].xyz;
					vec3 a = tela_puntos[0].xyz;
					vec3 eje = b-a;
					float f = clamp(dot(p-a,eje)/max(dot(eje,eje),1e-8),0.0,1.0);
					vec3 d = p-mix(a,b,f);
					float r = tela_puntos[0].w;
					float h = dot(d,hombro);
					float separacion = length(d-h*hombro)/r;
					float margen = (1.0-smoothstep(0.4,1.9,separacion))*smoothstep(-2.0,-0.5,h/r);
					p += hombro*margen*max(0.0,1.12*r-h);
				}
			}
			p = tela_fuera(p,n,tela_puntos[lado],tela_puntos[lado+1],hombro);
			p = tela_fuera(p,n,tela_puntos[lado+1],tela_puntos[lado+2],normalize(atras+fuera*0.4+y*(tela_corta ? 1.5 : 0.25)));
			p = tela_fuera(p,n,tela_puntos[lado+3],tela_puntos[lado+4],falda);
			p = tela_fuera(p,n,tela_puntos[lado+4],tela_puntos[lado+5],falda);
		}
		p = tela_fuera(p,n,tela_puntos[12],tela_puntos[13],normalize(atras+0.35*x+y*(tela_corta ? 2.0 : 0.35)));
		if (all(equal(anterior,p))) { break; }
	}
	return p;
}
"""
const PARTES := ["Arm","ForeArm","Hand","UpLeg","Leg","Foot"]
const RADIOS := [0.063,0.060,0.055,0.095,0.076,0.059]
const PRENDAS := {
	"capa_roja_v2_int":["ropa"], "capelina_campana_int":["ropa"],
	"aventurera_int":["oliva_canesu","vivo_oro","cuello_lino","ribete_oliva","broche_jade"],
	"teja_int":["panuelo","vivo_oro","pliegue"]
}
var sk: Skeleton3D
var huesos := PackedInt32Array()
var puntos := PackedVector4Array()
var materiales: Array[ShaderMaterial] = []
var brazal: Node3D
var escala := 1.0
var muestras := 0

func montar(esqueleto: Skeleton3D, prenda: MeshInstance3D, id: String) -> void:
	sk = esqueleto
	for lado in ["Left","Right"]:
		for parte in PARTES:
			var h := Equipo3D._hueso(sk,lado+parte)
			if h < 0:
				return
			huesos.append(h)
	puntos.resize(14)
	# Convertir el grosor en unidades de la malla al espacio local del esqueleto.
	for i in prenda.skin.get_bind_count():
		var h := sk.find_bone(prenda.skin.get_bind_name(i))
		if h >= 0:
			escala = (sk.get_bone_global_rest(h)*prenda.skin.get_bind_pose(i)).basis.x.length()
			break
	var pases := {}
	for i in prenda.mesh.get_surface_count():
		if not prenda.mesh.surface_get_name(i) in PRENDAS[id]:
			continue
		var m := prenda.get_active_material(i) as ShaderMaterial
		if m == null:
			continue
		# El material principal ya es exclusivo de la prenda. Los pases de
		# borde y silueta se comparten con el cuerpo y se aíslan aquí.
		_adaptar(m)
		while m.next_pass is ShaderMaterial:
			var original := m.next_pass as ShaderMaterial
			if pases.has(original):
				m.next_pass = pases[original]
				break
			var copia := original.duplicate() as ShaderMaterial
			pases[original] = copia
			m.next_pass = copia
			_adaptar(copia)
			m = copia
	if materiales.is_empty():
		return
	for mat in materiales:
		mat.set_shader_parameter("tela_corta",id != "capa_roja_v2_int")
		mat.set_shader_parameter("inspeccion_larga",sk.has_meta("inspeccion_equipo") and id=="capa_roja_v2_int")
	sk.skeleton_updated.connect(_actualizar)
	_actualizar()

func _adaptar(m: ShaderMaterial) -> void:
	var codigo := m.shader.code
	var encabezado := "void vertex() {"
	var inicio := encabezado+"\n	VERTEX = tela_apartar(VERTEX,NORMAL);"
	if codigo.contains(encabezado):
		codigo = codigo.replace(encabezado,CONTACTO+inicio)
	else:
		codigo += CONTACTO+inicio+"\n}\n"
	var parametros := {}
	for u in m.shader.get_shader_uniform_list():
		var valor: Variant = m.get_shader_parameter(u.name)
		if valor != null:
			parametros[u.name] = valor
	m.shader = MaterialPersonaje3D._shader_de(codigo)
	for clave in parametros:
		m.set_shader_parameter(clave,parametros[clave])
	materiales.append(m)

func _exit_tree() -> void:
	if is_instance_valid(sk) and sk.skeleton_updated.is_connected(_actualizar):
		sk.skeleton_updated.disconnect(_actualizar)

func _actualizar() -> void:
	if not is_inside_tree():
		return
	for i in 12:
		var pose := sk.get_bone_global_pose(huesos[i])
		var p := pose.origin
		puntos[i] = Vector4(p.x,p.y,p.z,RADIOS[i%6]*escala)
	if not is_instance_valid(brazal):
		for n in sk.get_children():
			if n is BoneAttachment3D:
				for pieza in n.get_children():
					if pieza.get_meta("equipo_id","") == Equipo3D.BRAZAL_ID:
						brazal = pieza
	if is_instance_valid(brazal) and brazal.visible:
		var pieza := sk.get_bone_global_pose(huesos[1])*brazal.transform
		var base := pieza.basis*preload("res://jugador/engarces.gd").tubo()
		var radio := 0.052*maxf(base.x.length(),base.z.length())
		for j in 2:
			var extremo := pieza.origin+base.y*(0.031 if j==0 else -0.031)
			puntos[12+j] = Vector4(extremo.x,extremo.y,extremo.z,radio)
	else:
		puntos[12] = Vector4.ZERO
		puntos[13] = Vector4.ZERO
	for mat in materiales:
		mat.set_shader_parameter("tela_puntos",puntos)
	muestras += 1


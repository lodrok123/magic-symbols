extends Node

## El vértice ya ha pasado por el Skin. El esqueleto y la malla de Ropa3D
## comparten origen y ejes. Una cápsula por tramo y otra para el brazal.
const CONTACTO := """
uniform vec4 tela_puntos[16];
uniform bool faldon_loberno = false;
uniform bool cuero_sumicio = false;
uniform vec4 bolsa_sumicio = vec4(0.0);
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

// Proyectar el antebrazo y la mano en el plano del paño. Si la muñeca
// ya cruzó la tela, mantener la salida del mismo lado durante la flexión.
vec3 manos_fuera(vec3 p, vec3 x, vec3 atras) {
	for (int j=0; j<2; j++) {
		vec3 fuera = j==0 ? x : -x;
		vec3 salida = faldon_loberno ? normalize(atras*0.52-fuera) : normalize(atras-fuera*0.18);
		float empuje = 0.0;
		for (int k=0; k<2; k++) {
			vec4 a = tela_puntos[1+j*6+k];
			vec4 b = k==0 ? tela_puntos[2+j*6] : tela_puntos[14+j];
			vec3 eje = b.xyz-a.xyz;
			vec3 eje_proyectado = eje-salida*dot(eje,salida);
			float f = clamp(dot(p-a.xyz,eje_proyectado)/max(dot(eje_proyectado,eje_proyectado),1e-12),0.0,1.0);
			vec3 d = p-a.xyz-eje*f;
			float r = mix(a.w,b.w,f);
			float axial = dot(d,salida);
			float lateral = length(d-axial*salida)/r;
			float zona = (1.0-smoothstep(0.78,2.65,lateral))*smoothstep(-5.4,-3.1,axial/r);
			empuje = max(empuje,min((faldon_loberno ? 1.25 : 3.8)*r,1.35*r-axial)*zona);
		}
		p += salida*empuje;
	}
	return p;
}

vec3 tela_apartar(vec3 p, vec3 n, vec2 patron) {
	float altura_reposo = patron.y;
	// En Sumicio UV2.x distingue el paño largo (0) de la esclavina (1 a 2).
	// La costura interior sigue el esqueleto bajo la esclavina sin duplicar
	// el empuje del codo sobre las dos capas de tela.
	bool esclavina = !tela_corta && patron.x > 0.5;
	vec3 cosido = p;
	if (tela_puntos[0].w <= 0.0) { return p; }
	vec3 x = normalize(tela_puntos[0].xyz-tela_puntos[6].xyz);
	vec3 y = normalize(tela_puntos[0].xyz+tela_puntos[6].xyz-tela_puntos[3].xyz-tela_puntos[9].xyz);
	vec3 atras = normalize(cross(y,x));
	vec3 centro = (tela_puntos[3].xyz+tela_puntos[9].xyz)*0.5;
	if (cuero_sumicio) {
		// El cuero se aparta de los muslos. El bolso rígido y las
		// hebillas se guían por sus huesos, sin deformar la solapa.
		if (patron.x > 0.75 || altura_reposo >= 0.924) { return p; }
		float fuerza = 1.0-smoothstep(0.835,0.924,altura_reposo);
		for (int lado=3; lado<=9; lado+=6) {
			vec3 a = tela_puntos[lado].xyz;
			vec3 eje = tela_puntos[lado+1].xyz-a;
			float k = clamp(dot(p-a,eje)/max(dot(eje,eje),1e-12),0.0,1.0);
			vec3 d = p-a-k*eje;
			float radio = tela_puntos[lado].w * (patron.x > 0.25 ? 1.19 : 1.28);
			float largo = length(d);
			p += d*(fuerza*max(0.0,radio-largo)/max(largo,1e-6));
		}
		return p;
	}
	if (faldon_loberno) { return manos_fuera(p,x,atras); }
	// En la espalda, el brazo desplaza el paño y la esclavina en la misma
	// dirección. UV2.x guarda también el solape posterior de la esclavina.
	if (!tela_corta) {
		float union_tela = esclavina ? clamp(patron.x-1.0,0.0,1.0) : smoothstep(0.75,0.93,altura_reposo);
		if (union_tela > 0.0) {
			float ajuste = 0.0;
			for (int lado=0; lado<12; lado+=6) {
				vec3 origen = tela_puntos[lado].xyz;
				vec3 eje = tela_puntos[lado+1].xyz-origen;
				vec3 eje_proyectado = eje-atras*dot(eje,atras);
				float f = clamp(dot(p-origen,eje_proyectado)/max(dot(eje_proyectado,eje_proyectado),1e-12),0.0,1.0);
				vec3 d = p-origen-eje*f;
				float axial = dot(d,atras);
				float r = tela_puntos[lado].w;
				float lateral = length(d-axial*atras)/r;
				float zona = (1.0-smoothstep(0.52,2.25,lateral))*smoothstep(-2.7,-1.2,axial/r);
				float margen = esclavina ? 1.86 : 1.36;
				ajuste = max(ajuste,zona*(margen*r-axial));
			}
			p += atras*ajuste*union_tela;
			cosido = p;
		}
	}
	float ancho = length(tela_puntos[3].xyz-tela_puntos[9].xyz);
	float espalda = smoothstep(0.05,0.65,dot(p-centro,atras)/max(ancho,1e-6));
	for (int pasada=0; pasada<3; pasada++) {
		vec3 anterior = p;
		for (int lado=0; lado<12; lado+=6) {
			vec3 fuera = lado==0 ? x : -x;
			vec3 falda = normalize(mix(fuera,atras,espalda));
			vec3 hombro = normalize(fuera+atras+y*((tela_corta || esclavina) ? 2.8 : 0.8));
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
	if (tela_corta || esclavina) { return p; }
	p = mix(p,cosido,smoothstep(0.90,1.05,altura_reposo));
	if (altura_reposo >= 1.04) { return p; }
	// UV2.y contiene la altura de corte, incluso al rodar o caer.
	// La esclavina sigue el hombro, sin arrastrarla con la muñeca.
	p = mix(p,manos_fuera(p,x,atras),1.0-smoothstep(0.82,1.04,altura_reposo));
	if (bolsa_sumicio.w > 0.0) {
		p = tela_fuera(p,n,bolsa_sumicio,bolsa_sumicio,atras);
	}
	return p;
}
"""
const PARTES := ["Arm","ForeArm","Hand","UpLeg","Leg","Foot"]
const RADIOS := [0.063,0.060,0.055,0.095,0.076,0.059]
const PRENDAS := {
	"chaleco_rojo_int":["cuero_sumicio"],
	"capa_roja_v2_int":["ropa"], "capelina_campana_int":["ropa"],
	"aventurera_int":["oliva_canesu","vivo_oro","cuello_lino","ribete_oliva","broche_jade"],
	"loberno_int":["ropa","panuelo","vivo_oro","pliegue"],
	"teja_int":["panuelo","vivo_oro","pliegue"]
}
var sk: Skeleton3D
var huesos := PackedInt32Array()
var puntos := PackedVector4Array()
var materiales: Array[ShaderMaterial] = []
var brazal: Node3D
var escala := 1.0
var muestras := 0
var _bolsa := -1
var dedos := PackedInt32Array()

func montar(esqueleto: Skeleton3D, prenda: MeshInstance3D, id: String) -> void:
	sk = esqueleto
	for lado in ["Left","Right"]:
		for parte in PARTES:
			var h := Equipo3D._hueso(sk,lado+parte)
			if h < 0:
				return
			huesos.append(h)
	puntos.resize(16)
	if id == "capa_roja_v2_int":
		_bolsa = sk.find_bone("capa_zurron_sumicio")
	if id in ["loberno_int","capa_roja_v2_int"]:
		for lado in ["Left","Right"]:
			dedos.append(Equipo3D._hueso(sk,lado+"HandMiddle3"))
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
		var falda: bool = id=="loberno_int" and prenda.mesh.surface_get_name(i)=="ropa"
		m.set_shader_parameter("faldon_loberno",falda)
		while m.next_pass is ShaderMaterial:
			var original := m.next_pass as ShaderMaterial
			if pases.has([original,falda]):
				m.next_pass = pases[[original,falda]]
				break
			var copia := original.duplicate() as ShaderMaterial
			pases[[original,falda]] = copia
			m.next_pass = copia
			_adaptar(copia)
			copia.set_shader_parameter("faldon_loberno",falda)
			m = copia
	if materiales.is_empty():
		return
	for mat in materiales:
		mat.set_shader_parameter("cuero_sumicio",id=="chaleco_rojo_int")
		mat.set_shader_parameter("tela_corta",id != "capa_roja_v2_int")
		mat.set_shader_parameter("inspeccion_larga",sk.has_meta("inspeccion_equipo") and id=="capa_roja_v2_int")
	sk.skeleton_updated.connect(_actualizar)
	_actualizar()

func _adaptar(m: ShaderMaterial) -> void:
	var codigo := m.shader.code
	var encabezado := "void vertex() {"
	var inicio := encabezado+"\n	VERTEX = tela_apartar(VERTEX,NORMAL,UV2);"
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
	for j in dedos.size():
		var h := dedos[j]
		var muneca := puntos[2+6*j]
		var extremo := sk.get_bone_global_pose(h).origin if h>=0 else Vector3(muneca.x,muneca.y,muneca.z)
		puntos[14+j] = Vector4(extremo.x,extremo.y,extremo.z,0.049*escala)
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
		if _bolsa >= 0:
			var centro := sk.get_bone_global_pose(_bolsa).origin
			mat.set_shader_parameter("bolsa_sumicio",Vector4(centro.x,centro.y,centro.z,0.127*escala))
	muestras += 1


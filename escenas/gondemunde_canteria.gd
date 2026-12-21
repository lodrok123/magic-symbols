extends RefCounted
## Cantería de Gondemunde. Las seis caras comparten los vértices de las
## aristas. La plantilla guarda por separado el núcleo y la normal del bisel.
const ROCA = preload("res://arte/pure_nature/texturas/PureNature_Mountains__T__RockDetail_n.png")
const UNIFORMES = """
uniform sampler2D roca_fina : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
vec2 huella(vec2 uv) {
	return texture(roca_fina,uv).rg*2.-1.;
}
vec3 veta(vec3 p, vec3 n){
	vec3 w=pow(abs(n),vec3(4.));
	w/=max(dot(w,vec3(1.)),.001);
	vec2 a=huella(p.zy);
	vec2 b=huella(p.xz);
	vec2 c=huella(p.xy);
	vec3 r=vec3(0.,a.y,a.x)*w.x + vec3(b.x,0.,b.y)*w.y + vec3(c.x,c.y,0.)*w.z;
	return r-n*dot(n,r);
}
"""
const ACABADO = """
	vec3 n=normalize(piedra_n);
	vec3 q=piedra_p;
	float sesgo=COLOR.a;
	vec3 uvw=q*vec3(.72,.85,.72)+vec3(sesgo,0.,sesgo);
	vec3 grano=veta(uvw,n)*.397+veta(uvw*3.13+vec3(1.2,0.,.7),n)*.165;
	vec3 relieve=normalize(n+grano);
	NORMAL=normalize(mat3(VIEW_MATRIX)*relieve);
	float poros=mancha_roca(q*74.+sesgo);
	float estrato=mancha_roca(q*vec3(3.2,12.,3.2)+sesgo*7.+brocha);
	float ocre=smoothstep(.43,.88,estrato*.64+poros*.36);
	ALBEDO*=mix(vec3(.86,.88,.90),vec3(1.16,1.095,.99),ocre);
	ALBEDO*=.94+.14*poros-.18*min(1.,length(grano));
	ROUGHNESS=clamp(ROUGHNESS-.16+.18*poros,.48,.96);
"""

var centros:=PackedVector3Array()
var direccion:=PackedVector3Array()
var caras:=PackedInt32Array()
var puntos:=PackedVector3Array()
var normales:=PackedVector3Array()
var colores:=PackedColorArray()
var indices:=PackedInt32Array()

func _init():
	# Cuatro tramos por cuarto de círculo y un apoyo en el centro de la cara.
	var radios:=[-1.,-.4142,0.,0.,0.,.4142,1.]
	var usados:={}
	for eje in 3:
		for lado in [0,6]:
			var cara:=PackedInt32Array()
			for i in 7:
				for j in 7:
					var v:=Vector3i()
					v[eje]=lado
					v[(eje+1)%3]=i
					v[(eje+2)%3]=j
					if not usados.has(v):
						usados[v]=centros.size()
						centros.append((Vector3(v)-Vector3.ONE*3.).sign())
						direccion.append(Vector3(radios[v.x],radios[v.y],radios[v.z]).normalized())
					cara.append(usados[v])
					if i==0 or j==0: continue
					var k:=i*7+j
					var a:=cara[k-8]
					var b:=cara[k-7]
					var c:=cara[k]
					var d:=cara[k-1]
					if lado==6: caras.append_array(PackedInt32Array([a,b,c,a,c,d]))
					else: caras.append_array(PackedInt32Array([a,d,c,a,c,b]))

func labrar(marco:Transform3D,tam:Vector3,color:Color,rng:RandomNumberGenerator,curva:=0.):
	var mitad:=tam*.5
	# Misma secuencia de sorteos que la piedra de Rebote para mantener la
	# distribución del resto de la escena al cambiar de talla.
	var radio:=minf(.072,mitad[mitad.min_axis_index()]*.34)*rng.randf_range(.66,1.04)
	var desgaste:=PackedFloat32Array()
	for i in 8:
		desgaste.append(rng.randf_range(-.23,.38) if i!=2 or rng.randf()>.4 else .88)
	var base:=puntos.size()
	var losa:=tam.y<.24 and tam.x>.23 and tam.z>.24 and marco.origin.y<.06
	var semilla:=fposmod(marco.origin.dot(Vector3(.531,.337,.719)),1.)
	var centro:=mitad-Vector3.ONE*radio
	for i in centros.size():
		var s:=centros[i]
		var n:=direccion[i]
		var k:=int(s.x>0.)+2*int(s.y>0.)+4*int(s.z>0.)
		var d:=desgaste[k]
		var esquina:=absf(s.x*s.y*s.z)
		var corte:=radio*d*(.24+.68*esquina)
		var plano:=s*centro+n*radio-s*corte
		if losa:
			# El desgaste lateral de una losa continúa por todo su grosor.
			var rotura:=desgaste[k & 5]
			plano-=Vector3(s.x,0,s.z)*radio*maxf(rotura,0.)*.83
		var mella:=n.lerp(s.normalized(),maxf(d,0.)*.29*esquina)
		if curva>0.:
			# Dovelas en planta. Las juntas confluyen en el eje del pozo.
			var yaw:=plano.x/curva
			plano=Vector3(sin(yaw)*(curva+plano.z),plano.y,cos(yaw)*(curva+plano.z)-curva)
			mella=mella.rotated(Vector3.UP,yaw)
		puntos.append(marco*plano)
		normales.append(marco.basis*mella.normalized())
		var canto:=1.-absf(n[n.abs().max_axis_index()])
		var tono:=color*(1.-canto*.43-.075*d)
		tono.a=semilla
		colores.append(tono)
	for k in caras: indices.append(base+k)

func volcar(malla:ArrayMesh,material:ShaderMaterial):
	if puntos.is_empty(): return
	var datos:=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=puntos
	datos[Mesh.ARRAY_NORMAL]=normales
	datos[Mesh.ARRAY_COLOR]=colores
	datos[Mesh.ARRAY_INDEX]=indices
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	malla.surface_set_material(malla.get_surface_count()-1,material)
	puntos=PackedVector3Array()
	normales=PackedVector3Array()
	colores=PackedColorArray()
	indices=PackedInt32Array()


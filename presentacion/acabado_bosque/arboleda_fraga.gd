extends Node
## Árboles compartidos por lotes. La geometría se construye una vez por silueta.
const PINCEL = preload("res://presentacion/acabado_bosque/pintado/pinceles.png")
const COLORES = [
	["082e35","0d5852","49843e","9fba35","ffe36c"],
	["38253b","873e33","cc5722","f69732","ffdf83"],
	["182443","22516b","298885","7bcac1","e1f4e3"]
]
var rng := RandomNumberGenerator.new()
var vertices := PackedVector3Array()
var normales := PackedVector3Array()
var tonos := PackedColorArray()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
var material := ShaderMaterial.new()
var originales := {}
var modelos := {}

const SIN_CAMBIO := 1000.0        ## u: más que cualquier mapa
const FUSTE: ArrayMesh = preload("res://arte/ambar/02_Fuste.res")

# El pie comparte instancia, descarte de cámara y viento con su copa.
# Alfa cero identifica el atlas. Va también en la lista lejana (31/12, Pablo: «árboles apareciendo de distinta calidad»): sin él, de lejos
# se veía el tronco simple, fino y oscuro, y al acercarse saltaba al de Ámbar.
func _pie_ambar():
	var datos := FUSTE.surface_get_arrays(0)
	var pos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
	var tex: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV]
	var inicio := vertices.size()
	for i in pos.size():
		var p := pos[i]
		p.y = p.y * .83 - .022
		punto(p,nor[i],tex[i],Color(0,.5,.5,0))
	for i in datos[Mesh.ARRAY_INDEX]:
		indices.append(inicio+i)
		lejos.append(inicio+i)

func punto(p:Vector3,n:Vector3,u:Vector2,c:Color):
	vertices.append(p)
	normales.append(n.normalized())
	uv.append(u)
	tonos.append(c)

func cara(a:int,b:int,c:int):
	indices.append(a)
	indices.append(b)
	indices.append(c)
	if tonos[a].r<.5 or tonos[a].r>.9:
		lejos.append(a)
		lejos.append(b)
		lejos.append(c)

func rama(path:Array, radios:Array, lados:int):
	# Curva de Catmull-Rom. Los anillos intermedios mantienen la anchura
	# del nacimiento de la rama y eliminan los codos de la poligonal.
	if lados>=5:
		var controles:=path
		var gruesos:=radios
		path=[]
		radios=[]
		for i in controles.size()-1:
			var a:Vector3=controles[maxi(0,i-1)]
			var b:Vector3=controles[i]
			var c:Vector3=controles[i+1]
			var d:Vector3=controles[mini(i+2,controles.size()-1)]
			path.append(b)
			radios.append(gruesos[i])
			path.append(b.cubic_interpolate(c,a,d,.5))
			radios.append(lerpf(gruesos[i],gruesos[i+1],.54))
		path.append(controles.back())
		radios.append(gruesos.back())
	var inicio := vertices.size()
	var eje := Vector3.RIGHT
	var largo := 0.
	for j in path.size():
		var d:Vector3=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		if absf(eje.dot(d))>.97:eje=Vector3.FORWARD
		var b:=d.cross(eje).normalized()
		eje=b.cross(d).normalized()
		if j>0:largo+=path[j].distance_to(path[j-1])
		for i in lados+1:
			var a:=TAU*i/lados+.067*j
			var n:=cos(a)*eje+sin(a)*b
			var p:Vector3=path[j]+n*radios[j]*(1.+.13*cos(a*3.))
			punto(p,n,Vector2(float(i)/lados,largo),Color(0,.5,.5,1))
			if j and i:
				var k:=inicio+j*(lados+1)+i
				cara(k,k-1,k-lados-2)
				cara(k,k-lados-2,k-lados-1)

# Casquetes superpuestos con bordes de hojas en relieve.
func mata(centro:Vector3,r:Vector3,rasgo:float):
	var base:=vertices.size()
	var giro:=rng.randf()*TAU
	for j in 6:
		var lat:float=-PI*.5+j*PI/5.
		for i in 10:
			var a:=giro+TAU*i/10.+j*.3
			var n:=Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat))
			var lobulo:=.735+.107*sin(a*3.+giro)+.084*cos(a*5.+lat*3.)
			var p:=centro+n*r*lobulo
			p.y+=.17*r.y*cos(a*3.-giro)*cos(lat)
			var color:=Color(1.,.49+.32*n.y,rasgo,1.)
			punto(p,n,Vector2.ZERO,color)
			if j:
				var k:=base+j*10+i
				var l:=base+j*10+(i+1)%10
				cara(k,l,l-10)
				cara(k,l-10,k-10)
	for i in (19 if pino else 39):
		var a:=giro+i*2.4
		var h:=rng.randf_range(-.69,.99)
		var lado:=Vector3(cos(a),0,sin(a))
		var n:=lado*sqrt(1.-h*h)+Vector3.UP*h
		var p:=centro+n*r*(.765+.099*sin(a*3.+giro))
		var u:=Vector3(-sin(a),0,cos(a))*r.x*.215
		var v:=(lado-Vector3.UP*(rng.randf_range(-.26,.94)-h*.36))*r.x*rng.randf_range(.31,.52)
		var b:=vertices.size()
		var color:=Color(1.,.54+.31*h,rasgo,1.)
		var normal:=(n+Vector3.UP*.38).normalized()
		color.r=.72
		punto(p-u,normal,Vector2(0,0),color)
		punto(p+u,normal,Vector2(1,0),color)
		punto(p+v+u,normal,Vector2(1,1),color)
		punto(p+v-u,normal,Vector2(0,1),color)
		cara(b,b+1,b+2)
		cara(b,b+2,b+3)
		# Conserva la silueta de los brotes en la malla lejana.
		if i%3==0:
			lejos.append_array(PackedInt32Array([b,b+1,b+2,b,b+2,b+3]))

func crear(nombre:String,alto:float,torcido:=false)->ArrayMesh:
	rng.seed=nombre.hash()
	vertices.clear()
	normales.clear()
	tonos.clear()
	uv.clear()
	indices.clear()
	var v:=Vector3.UP
	var giro:=rng.randf()*TAU
	lejos.clear()
	pino=nombre.begins_with('SM_Pine') or nombre.begins_with('SM_Fir') or nombre.begins_with('SM_Spruce')
	if pino:
		conifera(giro)
	else:
		var curva:=Vector3(cos(giro),0,sin(giro))
		var ancho:=1.17 if nombre.contains("BigTree") else (.84 if nombre.contains("Elm") else 1.)
		var c1:=v*.92+curva*(.41 if torcido else .19)
		var c2:=v*1.64-curva*(.24 if torcido else .045)
		var c3:=v*2.48+curva*(.32 if torcido else .12)
		rama([-v*.21, v*.23,c1,c2,c3,v*3.75],[.50,.34,.25,.21,.15,.035],9)
		var fin_tronco := indices.size()
		for i in 6:
			var a:=giro+i*TAU/6.
			var d:=Vector3(cos(a),0,sin(a))
			var raiz:=d*rng.randf_range(.32,.54)
			rama([c1*rng.randf_range(.32,.83),raiz+v*.12,raiz*1.52+curva*.14,raiz*2.35-v*.18],[.16,.135,.074,.014],6)
		indices.resize(fin_tronco)
		# Fuera la base ensanchada del tronco simple y sus raíces: el pie es el de Ámbar, igual de cerca que de lejos.
		indices = indices.slice(3 * 9 * 6)
		lejos = indices.duplicate()
		_pie_ambar()
		# Dos alturas de horquillas. Los brotes terminales crecen hacia fuera,
		# dejando huecos de cielo entre grupos en lugar de una corona esférica.
		var dominante:=rng.randf_range(.18,.37)
		for i in 7:
			var a:=giro+i*2.4+rng.randf_range(-.32,.32)
			var d:=Vector3(cos(a),0,sin(a))
			var lado:=Vector3(-d.z,0,d.x)
			var fuerza:=rng.randf_range(.76,1.09)
			var inicio:=c2.lerp(c3,float(i)/7.)
			var punta:=d*rng.randf_range(.94,1.54)*ancho+v*(2.29+.207*i+.14*sin(a*2.))+curva*dominante
			var codo:=inicio.lerp(punta,.45)+lado*.105-v*.072
			var horquilla:=codo.lerp(punta,.53)+d*.11
			rama([inicio-d*.09,codo,horquilla,punta],[.17,.109,.066,.021],7)
			var signo:float=1. if i%2==0 else -1.
			var hijo:=horquilla+lado*signo*.71+d*.21+v*.43
			var nieto:=punta-lado*.47*signo+d*.33-v*.23
			rama([codo,hijo-v*.20-d*.11,hijo],[.086,.053,.012],6)
			rama([horquilla,nieto-d*.17-v*.14,nieto],[.058,.031,.009],5)
			if torcido and i%3!=1:
				# Horquilla sin follaje y dos espolones que vuelven hacia el tronco.
				var gancho:=punta+d*.46+v*(.59+.24*signo)+lado*signo*.28
				var pico:=gancho-d*.18+v*.49-lado*.24
				rama([punta,punta+d*.45+v*.11,gancho,pico,pico+d*.21+v*.12],[.077,.059,.042,.026,.004],6)
				rama([gancho,gancho+lado*.32-d*.08,gancho+lado*.55+v*.32],[.039,.021,.004],5)
				rama([nieto,nieto+d*.38+v*.08,nieto+d*.45+v*.43,nieto+d*.71+v*.51],[.049,.03,.021,.004],5)
				if i%2==0:continue
			if i%2==0:
				var ramita:=codo+d*.51+lado*.42*signo+v*.03
				rama([codo,ramita-d*.21-v*.085,ramita],[.043,.031,.008],5)
				mata(ramita,Vector3(.34,.21,.33),.47)
			var tinte:=rng.randf_range(.2,.82)
			if torcido:
				mata(hijo,Vector3(.51,.28,.46),tinte*.74)
				continue
			mata(punta,Vector3(.78*ancho,.51,.77*ancho)*fuerza,tinte)
			mata(hijo,Vector3(.55,.41,.58),tinte*.86)
			mata(nieto,Vector3(.43,.285,.4),tinte*.73)
		mata(v*3.82+curva*.27,Vector3(.93,.65,.81)*(.65 if torcido else 1.),.65)
		mata(v*3.68-curva*.54,Vector3(.68,.54,.73),.52)
	for i in vertices.size():
		var p:=vertices[i]
		var n:=normales[i]
		vertices[i]=Vector3(p.x,-p.z,p.y)*alto/4.55
		normales[i]=Vector3(n.x,-n.z,n.y)
	var datos:=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=vertices
	datos[Mesh.ARRAY_NORMAL]=normales
	datos[Mesh.ARRAY_COLOR]=tonos
	datos[Mesh.ARRAY_TEX_UV]=uv
	datos[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos,[],{.016:lejos})
	mesh.surface_set_material(0,material)
	mesh.resource_name=nombre
	return mesh

const SH = """
shader_type spatial;
render_mode cull_disabled;
global uniform vec4 oc_jugador;
global uniform vec4 vi_viento;
uniform sampler2D corteza_ambar:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D brotes:filter_linear_mipmap,repeat_disable;
uniform sampler2D trazo: repeat_enable,filter_linear_mipmap;
uniform vec3 sombra:source_color;
uniform vec3 profundo:source_color;
uniform vec3 medio:source_color;
uniform vec3 claro:source_color;
uniform vec3 punta:source_color;
uniform float dia=1.;
uniform bool torcido_f=false;
uniform sampler2D vecinos:filter_nearest,repeat_disable;
varying vec3 mundo;
varying vec3 normal_real;
varying float azar;
varying float despeje;
void vertex(){
	vec3 origen=MODEL_MATRIX[3].xyz;
	azar=fract(sin(dot(floor(origen.xz*4.),vec2(17.27,5.62)))*3645.);
	float altura=VERTEX.z;
	// Si el eje del tronco se alinea con la jugadora se retira el ejemplar
	// completo para no dejar ramas sueltas sobre el círculo de oclusión.
	vec3 ojo=(VIEW_MATRIX*vec4(oc_jugador.xyz,1.)).xyz;
	vec3 pie=(VIEW_MATRIX*vec4(origen,1.)).xyz;
	vec3 alto=(VIEW_MATRIX*vec4(origen+vec3(0.,3.8,0.),1.)).xyz;
	vec2 a=pie.xy;
	vec2 b=alto.xy;
	if(PROJECTION_MATRIX[3][3]<.5){
		a*=ojo.z/min(-.1,pie.z);
		b*=ojo.z/min(-.1,alto.z);
	}
	float t=clamp(dot(ojo.xy-a,b-a)/max(.001,dot(b-a,b-a)),0.,1.);
	float distancia=length(mix(a,b,t)-ojo.xy);
	despeje=(1.-smoothstep(.42,.82,distancia))*smoothstep(-.4,.04,mix(pie.z,alto.z,t)-ojo.z);
	
	// Las raíces se quedan en su celda. La horquilla se abre hacia el hueco libre.
	vec2 celda_f=mod(floor(origen.xz*3.),vec2(textureSize(vecinos,0)));
	vec3 vecindad=texelFetch(vecinos,ivec2(celda_f),0).rgb;
	float copa_f=smoothstep(.22,2.1,altura);
	vec2 inclinacion_f=vec2(cos(azar*31.),sin(azar*31.));
	vec2 deriva_f=((vecindad.rg*2.-1.)*.48+inclinacion_f*.28)*copa_f;
	// Un porte por ejemplar, estable en los lotes de cerca y de lejos.
	float porte_f=fract(azar*13.47);
	float ancho_f=porte_f<.33 ? .83 : (porte_f<.7 ? 1.13 : 1.);
	float alto_f=porte_f<.33 ? 1.14 : (porte_f<.7 ? .91 : 1.);
	float giro_f=(torcido_f ? .37 : .095)*sin(altura*1.53+azar*6.28)*copa_f;
	mat2 torsion_f=mat2(vec2(cos(giro_f),sin(giro_f)),vec2(-sin(giro_f),cos(giro_f)));
	VERTEX.xy=torsion_f*VERTEX.xy*mix(1.,ancho_f,copa_f);
	NORMAL.xy=torsion_f*NORMAL.xy;
	VERTEX.xy+=copa_f*inclinacion_f*((torcido_f ? .44 : .15)*sin(altura*2.24)+.14*altura*(porte_f-.5));
	VERTEX.z*=(.82+azar*.14)*alto_f;
	VERTEX.z+=(.24+.19*sin(azar*23.))*copa_f;
	VERTEX.xy*=(.72+.115*azar)*mix(1.,.94-.11*vecindad.b+.102*cos(azar*41.),copa_f);
	VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(deriva_f.x,0.,deriva_f.y);
	VERTEX.xy+=.049*altura*vec2(cos(azar*6.),sin(azar*6.));
	mundo=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_real=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float vaiven=sin(TIME*1.6+dot(mundo.xz,vec2(.78,.46)));
	vec2 viento=vi_viento.xy*vaiven*(.018+.032*vi_viento.z)*COLOR.r;
	VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(viento.x,0.,viento.y);
}
void fragment(){
	if(oc_jugador.w>0. && !IN_SHADOW_PASS){
		if(despeje>.997)discard;
		if(despeje>.001 && fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))<despeje)discard;
		vec3 pv=(VIEW_MATRIX*vec4(oc_jugador.xyz,1.)).xyz;
		if(PROJECTION_MATRIX[3][3]<.5){
			float cerca=clamp(-pv.z*.41,2.2,4.6);
			float trama=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
			if(-VERTEX.z<cerca-.65 || smoothstep(cerca-.65,cerca,-VERTEX.z)<trama)discard;
		}
		vec2 f=VERTEX.xy;
		if(PROJECTION_MATRIX[3][3]<.5) f*=pv.z/VERTEX.z;
		float dist=length((f-pv.xy)*vec2(1.13,.91));
		float radio=oc_jugador.w*(COLOR.r<.5?.47:1.02);
		if(VERTEX.z>pv.z-.02 && dist<radio){
			float ruido=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
			if(dist<radio*.51 || smoothstep(radio*.51,radio,dist)<ruido) discard;
		}
	}
	float acento=0.;
	if(COLOR.r>.5 && COLOR.r<.9){
		vec2 hoja=texture(brotes,UV).rg;
		if(hoja.r<.44)discard;
		acento=(hoja.g-.28)*.26;
	}
	vec3 n=normalize(normal_real);
	float sol=dot(n,normalize(vec3(-.69,.75,-.33)));
	vec2 p=mundo.xz+vec2(.38,-.88)*mundo.y;
	vec4 grano=texture(trazo,p*vec2(.34,.48));
	vec4 brocha=texture(trazo,p*vec2(.13,.25)+grano.r*.047);
	float luz=acento+.24*sol+.46*COLOR.g+.19*COLOR.b+.13*azar+.37*(brocha.r-.5)+.28*(grano.r-.5);
	luz+=.074*sin(mundo.x*2.5+mundo.z*2.4)+.07*(grano.g-.4);
	float hueco=sin(mundo.x*.98-mundo.z*.69)+.56*cos(mundo.x*.52+mundo.z*1.35);
	luz+=.004+.14*hueco+.16*smoothstep(.22,.82,sol)*dia;
	float claro_l=smoothstep(.12,1.04,sin(mundo.x*.61-mundo.z*.41)+.57*cos(mundo.z*.93+mundo.x*.28));
	luz+=mix(-.212,.032,claro_l)*dia-.095*(1.-dia);
	float hoja_ext=1.-smoothstep(.80,.95,COLOR.r);
	luz+=.034*hoja_ext-.018*(1.-hoja_ext);
	// Los extremos captan el sol, la base recibe luz reflejada.
	luz=mix(luz,.53+(luz-.53)*.76,.55);
	luz+=hoja_ext*(.11*UV.y-.061);
	vec2 grupo_f=p*vec2(2.65,2.16)+brocha.gr*.25;
	vec2 mascara_f=textureGrad(brotes,fract(grupo_f),dFdx(grupo_f),dFdy(grupo_f)).rg;
	float detalle=mascara_f.g;
	// Muerde solo el perfil exterior del volumen de soporte, bajo las hojas.
	if(COLOR.r>.91 && !IN_SHADOW_PASS){
		float borde_f=abs(dot(n,mat3(INV_VIEW_MATRIX)*VIEW));
		if(borde_f<.39 && mascara_f.r<.39-borde_f*.86)discard;
		luz+=.062*(mascara_f.r-.35);
	}
	luz+=.19*(detalle-.21)+.11*(grano.r-.5);
	vec3 col=mix(sombra,profundo,smoothstep(.22,.39,luz));
	col=mix(col,medio,smoothstep(.45,.55,luz));
	col=mix(col,claro,smoothstep(.60,.78,luz));
	col=mix(col,punta,smoothstep(.77,1.01,luz));
	if(COLOR.r<.5){
		vec2 veta=texture(trazo,UV*vec2(1.7,.24)).rg;
		float surco=sin(UV.x*37.699+veta.r*4.+UV.y*1.8);
		float l=.41+.28*sol+.047*surco+.31*(veta.g-.3);
		col=mix(vec3(.032,.023,.025),vec3(.37,.162,.062),smoothstep(.15,.83,l));
		col=mix(col,profundo,.5*smoothstep(.48,.89,grano.r+n.y*.32));
		col+=vec3(.127,.068,.018)*smoothstep(.38,.57,sol)*smoothstep(.19,.62,veta.g);
		float musgo_f=smoothstep(.33,.64,.59*brocha.r+.41*grano.g+.15*n.y+.18*azar);
		col=mix(col,vec3(.108,.20,.041),musgo_f*.53);
		col*=mix(vec3(.82,.89,1.09),vec3(1.32,1.06,.77),azar);
		col+=vec3(.11,.055,.009)*claro_l*dia*smoothstep(.01,.56,sol);
		if(COLOR.a<.5){
			col=texture(corteza_ambar,UV).rgb*vec3(1.09,1.02,.96);
			col*=.95+.13*sol+.06*azar;
		}
		luz=.72;
	}
	col=mix(col*vec3(.48,.73,1.1),col,dia);
	col*=mix(vec3(.69,.84,.96),vec3(1.),mix(1.,claro_l,dia));
	if(torcido_f){
		vec3 fria_f=mix(vec3(.009,.013,.039),vec3(.067,.162,.148),smoothstep(.24,.74,luz));
		fria_f=mix(fria_f,vec3(.51,.224,.069),smoothstep(.78,.97,luz));
		col=COLOR.r<.5 ? col*vec3(.62,.54,.88)+vec3(.013,.006,.02) : fria_f;
	}
	ALBEDO=col;
	ROUGHNESS=.95;
	EMISSION=col*(.075+.65*dia)*mix(.62,1.17,smoothstep(.27,.85,luz));
}
"""
func montar(lugar):
	var sh:=Shader.new()
	sh.code=SH
	material.shader=sh
	material.set_shader_parameter("corteza_ambar",FUSTE.surface_get_material(0).albedo_texture)
	material.set_shader_parameter("trazo",PINCEL)
	material.set_shader_parameter("brotes",brote())
	paleta(0)
	if lugar.has_node("Pintura/BosqueV9"):
		plantas=lugar.get_node("Pintura/BosqueV9").windmat
		anterior=plantas.shader
		var flora:=Shader.new()
		flora.code=anterior.code.replace("uniform vec3 actor;","uniform vec3 actor; uniform int estacion=0;").replace("ALBEDO=c*vec3(.65,.76,.82);",SUELO)
		plantas.shader=flora
	var lotes=lugar.get_node("ArbolesPorDistancia")
	# Las vistas cercana y lejana comparten el mismo MultiMesh. Solo cambia
	# su recurso visual. El árbol talable y las piezas de juego son independientes.
	for grupo in [lotes.originales,lotes.cerca]:
		for nodo in grupo:
			var mm:MultiMesh=nodo.multimesh
			var orig:=mm.mesh
			var k:=orig.resource_name
			if not (k.begins_with("SM_Oak") or k.begins_with("SM_Elm") or k.begins_with("SM_BigTree") or k.begins_with("SM_Pine") or k.begins_with("SM_Fir") or k.begins_with("SM_Spruce")):continue
			if not modelos.has(k):
				modelos[k]=crear(k,orig.get_aabb().end.z)
			originales[mm]=orig
			mm.mesh=modelos[k]
	# Aquí no se cambia de copia nunca (31/12, Pablo: «sigo viendo popup»): se ven árboles a más de 18 u y el cambio saltaba en tronco, hojas y sombra.
	# Coste medido en el Bosque 01 (seis sitios): 2–10 % más de triángulos a la vista y 4–33 % más en sombra, sin subir el tiempo de la gráfica.
	lotes.radio=SIN_CAMBIO
	lotes.poner(lotes.modo)
	material.set_shader_parameter("vecinos",_vecinos(lotes.originales))
	print("Arboleda: ",modelos.size()," mallas compartidas en ",originales.size()," lotes")
	vertices.clear()
	normales.clear()
	tonos.clear()
	uv.clear()
	indices.clear()
	lejos.clear()
	_process(0.)
func paleta(i:int):
	i=clampi(i,0,COLORES.size()-1)
	if plantas:plantas.set_shader_parameter("estacion",i)
	var keys:=["sombra","profundo","medio","claro","punta"]
	for j in 5:material.set_shader_parameter(keys[j],Color(COLORES[i][j]))
func restaurar():
	if plantas:plantas.shader=anterior
	for mm in originales:mm.mesh=originales[mm]
	originales.clear()


# Máscara y valores de un brote de siete hojas. El canal verde separa
# los planos de la nervadura sin dibujar un contorno sobre cada hoja.
func brote()->ImageTexture:
	var img:=Image.create(128,128,false,Image.FORMAT_RG8)
	var hojas:=[
		[Vector2(64,5),Vector2(20,82),14.],
		[Vector2(64,0),Vector2(112,66),15.],
		[Vector2(64,17),Vector2(7,51),12.],
		[Vector2(63,26),Vector2(122,42),11.],
		[Vector2(64,34),Vector2(98,110),14.],
		[Vector2(61,25),Vector2(42,105),14.],
		[Vector2(62,41),Vector2(68,127),16.]]
	for j in hojas.size():
		var a:Vector2=hojas[j][0]
		var b:Vector2=hojas[j][1]
		var eje:=(b-a).normalized()
		for y in range(maxi(0,int(a.y)-14),mini(128,int(b.y)+15)):
			for x in range(maxi(0,int(minf(a.x,b.x))-16),mini(128,int(maxf(a.x,b.x))+17)):
				var p:=Vector2(x,y)-a
				var t:=p.dot(eje)/a.distance_to(b)
				if t<0 or t>1:continue
				var w:float=hojas[j][2]*pow(sin(t*PI),.79)*(1.+.11*sin(t*24.))
				var z:=p.cross(eje)-2.5*sin(t*PI)
				if absf(z)<w:
					img.set_pixel(x,y,Color(1.,.12+.053*j+.23*t+(.20 if z>0 else 0.),0.))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func conifera(giro:float):
	var v:=Vector3.UP
	rama([-v*.18,v*.23,v*1.6,v*3.,v*4.29],[.29,.21,.15,.1,.035],8)
	for i in 5:
		var a:=giro+i*TAU/5.
		var d:=Vector3(cos(a),0,sin(a))
		rama([v*.54,d*.29+v*.083,d*.72-v*.1],[.12,.1,.015],5)
	for j in 5:
		var h:=1.33+j*.65
		var r:=.96-j*.15
		for i in 5:
			var a:=giro+i*TAU/5.+j*2.35
			var d:=Vector3(cos(a),0,sin(a))
			var p:=v*(h+rng.randf_range(-.19,.18))+d*r*.64
			rama([v*(h+.12),p-v*.072,p+d*.17],[.071,.041,.013],5)
			mata(p,Vector3(r*.73,.43,r*.73),.16+rng.randf()*.46)
	mata(v*4.23,Vector3(.32,.54,.32),.58)

var plantas:ShaderMaterial
var anterior:Shader
var lejos:=PackedInt32Array()
var pino:=false
const SUELO = """
	vec3 alga_f=c*vec3(.65,.76,.82);
	float claros_f=smoothstep(.03,.24,c.g-c.b);
	float veta_f=.5+.5*sin(mundo.x*.76+mundo.z*.85);
	vec3 ocre_f=mix(alga_f*vec3(1.43,.78,.62),alga_f.grb*vec3(1.1,.95,.6),veta_f);
	vec3 frio_f=alga_f*vec3(.62,1.19,1.56)+vec3(.017,.053,.082)*edge;
	ALBEDO=mix(alga_f,estacion==1?ocre_f:frio_f,estacion==0?0.:claros_f*.88);
"""
func _process(_delta:float):
	var k:=1.-CicloDia3D.noche_k(CicloDia3D.HORA)
	if absf(k-ultimo)>.01:
		material.set_shader_parameter("dia",k)
		ultimo=k
var ultimo:=-1.

# Calculado una vez con las posiciones originales. Los lotes cercanos y lejanos
# consultan la misma dirección aunque cambie la distancia a la cámara.
func _vecinos(lotes:Array) -> ImageTexture:
	var grupos:={}
	var centros:={}
	var alcance:=2.8
	var limite:=0.
	for nodo in lotes:
		var mm:MultiMesh=nodo.multimesh
		if not originales.has(mm):continue
		for i in mm.instance_count:
			var p:Vector3=nodo.global_transform*mm.get_instance_transform(i).origin
			var xz:=Vector2(p.x,p.z)
			var id:=Vector2i((xz*3.).floor())
			if centros.has(id):continue
			centros[id]=xz
			limite=maxf(limite,maxf(absf(id.x),absf(id.y)))
			var g:=Vector2i((xz/alcance).floor())
			if not grupos.has(g):grupos[g]=[]
			grupos[g].append(xz)
	var lado:=clampi(nearest_po2(ceili(limite)+12),64,2048)
	var mapa:=Image.create(lado,lado,false,Image.FORMAT_RGBA8)
	mapa.fill(Color(.5,.5,0.))
	var juntos:=0
	for id in centros:
		var p:Vector2=centros[id]
		var g:=Vector2i((p/alcance).floor())
		var fuerza:=Vector2.ZERO
		var carga:=0.
		for dx in range(-1,2):
			for dz in range(-1,2):
				for otro in grupos.get(g+Vector2i(dx,dz),[]):
					var d:Vector2=p-otro
					var r:=d.length()
					if r<.01 or r>=alcance:continue
					var peso:=1.-smoothstep(.55,alcance,r)
					fuerza+=d*(peso/r)
					carga+=peso
		fuerza=fuerza.limit_length(1.)
		if carga>.2:juntos+=1
		mapa.set_pixel(posmod(id.x,lado),posmod(id.y,lado),Color(.5+.5*fuerza.x,.5+.5*fuerza.y,minf(1.,carga),1.))
	print("Vecindad ",juntos," / ",centros.size()," textura ",lado)
	return ImageTexture.create_from_image(mapa)

# La variante sombría solo se construye cuando se pide.
var retorcidos:={}
var oscuro:=false
func cambiar_forma(valor:bool) -> void:
	material.set_shader_parameter("torcido_f",valor)
	if oscuro==valor:return
	oscuro=valor
	for mm in originales:
		var base:Mesh=originales[mm]
		var clave:=base.resource_name
		if valor and not retorcidos.has(clave):
			retorcidos[clave]=crear(clave,base.get_aabb().end.z,true)
		mm.mesh=retorcidos[clave] if valor else modelos[clave]
	vertices.clear()
	normales.clear()
	tonos.clear()
	uv.clear()
	indices.clear()
	lejos.clear()

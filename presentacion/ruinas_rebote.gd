extends Node3D
## Fábrica de piedra del laboratorio. Una malla visual por recinto, sin cuerpos.
const PATINA := """
float azar_roca(vec3 v){
	v = fract(v*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float mancha_roca(vec3 p){
	vec3 i = floor(p);
	vec3 f = fract(p); f = f*f*(3.-2.*f);
	vec3 x = vec3(1.,0.,0.), y=x.zxy, z=x.yzx;
	return mix(mix(mix(azar_roca(i),azar_roca(i+x),f.x),mix(azar_roca(i+y),azar_roca(i+y+x),f.x),f.y),
		mix(mix(azar_roca(i+z),azar_roca(i+z+x),f.x),mix(azar_roca(i+z+y),azar_roca(i+z+y+x),f.x),f.y),f.z);
}
vec3 intemperie(vec3 p,vec3 n,vec3 original){
	float roca = mancha_roca(p*1.52);
	float canto = mancha_roca(p*5.7);
	float poro = mancha_roca(p*23.);
	float escurrido = mancha_roca(p*vec3(6.,.94,6.)+roca*.36);
	float zocalo = 1.-smoothstep(1.13,2.14,p.y+.58*(roca-.5));
	float agua = smoothstep(.5,.85,escurrido*.73+canto*.21+zocalo*.25);
	float alto = clamp(n.y,0.,1.);
	float musgo = smoothstep(.60,.78,.42*roca+.30*canto+.13*poro+.29*alto+.31*zocalo+.13*agua);
	float liquen = smoothstep(.68,.76,canto*.36+poro*.38+roca*.26);
	vec3 piedra = original*mix(vec3(.64,.74,.80),vec3(1.13,1.05,.87),roca*.72+alto*.28);
	piedra *= (.82+.23*poro+.11*canto)*(1.-.33*agua-.22*zocalo);
	piedra = mix(piedra,vec3(.42,.414,.279),liquen*.46);
	return mix(piedra,mix(vec3(.028,.052,.021),vec3(.145,.183,.042),canto)*(.83+.32*poro),musgo*.94);
}
"""
const MATERIAL := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 piedra_p;
varying vec3 piedra_n;
void vertex(){
	piedra_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	piedra_n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
""" + PATINA + """
void fragment(){
	ALBEDO = intemperie(piedra_p,normalize(piedra_n),COLOR.rgb);
	ROUGHNESS = .96;
}
"""
const GRIS := Color(.225,.216,.189)
const CLARA := Color(.39,.347,.248)
const OSCURA := Color(.095,.111,.111)
var st := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var suelo := 0.
var u := 2.3
var tr := Transform3D.IDENTITY

func _cara(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	var normal := ((b-a).cross(d-a)).normalized()
	var vertices := [a,d,c] if b==c else [a,d,c,a,c,b]
	for v in vertices:
		st.set_normal(tr.basis*normal)
		st.set_color(col)
		st.add_vertex(tr*v)

# Sillar de ocho esquinas, con bisel superior y pequeñas variaciones de talla.
func _bloque(pos:Vector3,tam:Vector3,col:Color,giro:=0.,inclina:=0.) -> void:
	var viejo := tr
	tr = tr*Transform3D(Basis(Vector3.UP,giro)*Basis(Vector3.BACK,inclina),pos)
	var x := tam.x*.5
	var z := tam.z*.5
	var h := tam.y*.5
	var k := minf(.138,minf(x,z)*rng.randf_range(.27,.53))
	var bis := minf(k*.76,h*.42)
	var puntos := [Vector3(-x+k,0,-z),Vector3(x-k,0,-z),Vector3(x,0,-z+k),Vector3(x,0,z-k),Vector3(x-k,0,z),Vector3(-x+k,0,z),Vector3(-x,0,z-k),Vector3(-x,0,-z+k)]
	# Erosión desigual de las aristas, estable entre visitas.
	var desgaste := []
	for i in 8:
		desgaste.append(rng.randf_range(.0,bis*.52) if i!=2 or rng.randf()>.4 else bis*1.72)
	var t := Vector3.UP*h
	for i in 8:
		var a:Vector3 = puntos[i]
		var b:Vector3 = puntos[(i+1)%8]
		var aa := a+t-Vector3.UP*bis
		var bb := b+t-Vector3.UP*bis
		var at := -Vector3.UP*float(desgaste[i])+a*Vector3(1.-bis/x,1.,1.-bis/z)+t
		var bt := -Vector3.UP*float(desgaste[(i+1)%8])+b*Vector3(1.-bis/x,1.,1.-bis/z)+t
		_cara(a-t,aa,bb,b-t,col)
		_cara(aa,at,bt,bb,col)
		_cara(at,t,t,bt,col)
	tr = viejo

func _p(x:float,z:float,h:=0.) -> Vector3:
	return Vector3((x+.5)*u,suelo+h,(z+.5)*u)

func _tramo(x:float,z:float,x2:float,z2:float,alto:=1.725) -> void:
	var a := _p(x,z)
	var b := _p(x2,z2)
	var largo := a.distance_to(b)
	var ang := 0. if x!=x2 else PI*.5
	var cuenta := maxi(1,roundi(largo/1.08))
	for i in cuenta:
		var v := a.lerp(b,(i+.5)/cuenta)
		var lon := largo/cuenta-.019
		var mat := GRIS.lerp(CLARA,rng.randf_range(.01,.32))
		_bloque(v+Vector3.UP*.135,Vector3(lon,.29,.63),OSCURA.lerp(GRIS,.41),ang)
		# Hiladas trabadas. Se conserva el espesor de las paredes de tiro.
		var cursos := maxi(2,roundi(alto/.36))
		var altura := (alto-.25)/cursos
		for j in cursos:
			var centro := v+Vector3.UP*(.25+(j+.5)*altura)
			var ancho := rng.randf_range(.342,.43)
			if j%2==1 and i<cuenta-1:
				centro += (b-a).normalized()*lon*.5
			elif j%2==1:
				for lado in [a,b]:
					_bloque(lado+lado.direction_to(v if lado==a else a)*lon*.25+Vector3.UP*(.25+(j+.5)*altura),Vector3(lon*.48,altura-.012,ancho),GRIS,ang)
				continue
			_bloque(centro,Vector3(lon-.014,altura-.015,ancho),GRIS.lerp(OSCURA,rng.randf_range(.0,.44)),ang,rng.randf_range(-.022,.022))
		if rng.randf()>.21:
			_bloque(v+Vector3.UP*(alto+.048),Vector3(lon,.18+rng.randf_range(-.043,.065),.56),mat,ang,rng.randf_range(-.065,.065))
			if rng.randf()<.31:
				_bloque(v+Vector3.UP*(alto+.213),Vector3(lon*.76,.243,.41),GRIS,ang+.07,rng.randf_range(-.15,.15))

func _pila(x:float,z:float,h:float,remate:=true) -> void:
	var p := _p(x,z)
	_bloque(p+Vector3.UP*.16,Vector3(1.01,.36,1.01),OSCURA.lerp(GRIS,.38))
	_bloque(p+Vector3.UP*.39,Vector3(.88,.16,.88),CLARA)
	var n := maxi(2,roundi((h-.46)/.44))
	var paso := (h-.46)/n
	for i in n:
		var r := .712+rng.randf_range(-.022,.03)
		_bloque(p+Vector3.UP*(.46+(i+.5)*paso),Vector3(r,paso-.012,r),GRIS.lerp(CLARA,rng.randf()*.35),rng.randf_range(-.047,.047))
	if remate and rng.randf()>.45:
		_bloque(p+Vector3.UP*(h+.045),Vector3(.85,.135,.85),OSCURA)
		_bloque(p+Vector3.UP*(h+.17),Vector3(.96,.18,.96),CLARA)
		_bloque(p+Vector3.UP*(h+.31),Vector3(.76,.14,.76),GRIS)
	else:
		_bloque(p+Vector3.UP*(h+.072),Vector3(.64,.21,.65),GRIS,.13,.11)

# Restos de arcos con arranques de distintas alturas. Se dejan caer los
# fragmentos dentro del recinto cerrado, sin invadir el suelo transitable.
func _nicho(x:float,z:float,giro:float) -> void:
	var previo := tr
	tr = Transform3D(Basis(Vector3.UP,giro),_p(x,z))
	var izquierda := 3 if x==8 else 1
	for lado in [-1,1]:
		var n := 5 if lado<0 or x==11 else 4
		for i in n:
			_bloque(Vector3(lado*1.04,.24+i*.465,.22),Vector3(.51,.46,.54),GRIS.lerp(CLARA,.07*i),rng.randf_range(-.1,.1))
		for i in (izquierda if lado<0 else 2 if n==5 else 0):
			var a := PI*(i+.5)/13.
			var centro := Vector3(lado*cos(a)*1.063,2.32+sin(a)*1.063,.21)
			_bloque(centro,Vector3(.274,.52,.57),GRIS.lerp(CLARA,.25),0.,PI*.5+lado*a)
	for i in 13:
		var tam := rng.randf_range(.095,.41)
		var lado:float = -1. if i%2 else 1.
		_bloque(Vector3(lado*rng.randf_range(.53,1.42),tam*.25,rng.randf_range(.42,1.02)),Vector3(tam*1.51,tam*.74,tam),GRIS.lerp(OSCURA,rng.randf()*.46),rng.randf_range(-1.,1.),rng.randf_range(-.51,.51))
	tr = previo

func _hiedra(x:float,z:float,giro:float,alto:=1.88) -> void:
	var previo := tr
	tr = Transform3D(Basis(Vector3.UP,giro),_p(x,z,alto))
	for i in 12:
		var dx := (i-5.5)*.136+rng.randf_range(-.06,.06)
		var largo := rng.randi_range(2,13)
		for j in largo:
			var a := Vector3(dx+.064*sin(i+float(j)*.82),.09-j*.102,.31+rng.randf_range(.015,.115))
			var der := Vector3(rng.randf_range(.069,.15),0,.026)
			var pie := Vector3(.04*rng.randf_range(-1,1),-.201,.051)
			var tono := Color(.018,.056,.031).lerp(Color(.155,.236,.044),rng.randf()*.76+.22*(1.-float(j)/largo))
			_cara(a,a+pie*.38-der,a+pie,a+pie*.38+der,tono)
	tr = previo

func _ventana(x:float,z:float,giro:float,ancho:float) -> void:
	var previo := tr
	tr = Transform3D(Basis(Vector3.UP,giro),_p(x,z))
	# Remates de los jambajes, nunca un puente a nivel del suelo.
	for lado in [-1,1]:
		var px:float = lado*ancho
		var marco := tr
		if x==9 and lado==1:
			tr = marco*Transform3D(Basis.from_scale(Vector3(1.,.53,1.)),Vector3.ZERO)
		for i in 4:
			_bloque(Vector3(px,.235+i*.454,.06),Vector3(.51,.447,.64),GRIS.lerp(CLARA,.18*i))
		_bloque(Vector3(px,1.88,.06),Vector3(.76,.19,.76),CLARA)
		_bloque(Vector3(px,2.1,.06),Vector3(.57,.30,.58),GRIS)
		tr = marco
	var cant := roundi(ancho*2.7)
	for i in cant:
		var w := ancho*2./cant
		var px := -ancho+(i+.5)*w
		_bloque(Vector3(px,.142,.258),Vector3(w-.013,.285,.28),GRIS.lerp(OSCURA,.34))
		_bloque(Vector3(px,.321,.248),Vector3(w-.022,.116,.337),CLARA.lerp(GRIS,rng.randf()*.48))
	tr = previo

func montar(id:int) -> void:
	rng.seed = 1903+id
	u = Terreno3D.casilla
	suelo = Terreno3D.y_pies([Vector2i(10,26),Vector2i(7,15),Vector2i(8,6)][id])
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match id:
		0:
			_tramo(6,22,6,27)
			_tramo(6,22,9,22)
			_tramo(9,22,9,24)
			_tramo(6,27,7.53,27)
			_tramo(7.54,27,10,27,.865)
			_tramo(9,23,10,23)
			_nicho(8,22,0.)
			_pila(6,22,2.78)
			_pila(6,27,2.14,false)
			_pila(9,22,2.47)
			_ventana(9,25.5,PI*.5,3.21)
			_hiedra(6,25.35,PI*.5)
			_hiedra(6.7,22,0.)
			_hiedra(9,23.5,PI*.5)
		1:
			_tramo(8,12,8,14)
			_tramo(8,16,8,18)
			_tramo(8,12,12,12)
			_tramo(8,18,11,18,.866)
			_tramo(11,12,11,18)
			_tramo(12,12,12,18)
			_nicho(11,13,-PI*.5)
			_ventana(8,15,-PI*.5,2.19)
			_pila(8,12,2.73)
			_pila(8,18,2.01,false)
			_pila(11,12,2.67,false)
			_pila(11,16,2.38)
			_pila(11,18,2.11)
			for k in [12.69,13.61,16.45,17.74]:
				_hiedra(8,k,-PI*.5)
			_hiedra(11,15,-PI*.5)
			_hiedra(11,17.5,-PI*.5)
		2:
			_tramo(6,3,12,3)
			_tramo(6,3,6,7)
			_tramo(9,5,10,5)
			_tramo(10,5,12,5,1.53)
			_tramo(10,5,10,7)
			_tramo(10,7,12,7)
			_tramo(12,3,12,7)
			_nicho(11,3,0.)
			_ventana(7.5,5,0.,3.21)
			_pila(6,3,2.68)
			_pila(6,7,1.86,false)
			_pila(8.42,3,2.38,false)
			_pila(10,5,1.78,false)
			_pila(10,7,2.1,false)
			_pila(12,3,2.51)
			_pila(12,7,2.1)
			for k in [6.8,7.69,9.12]:
				_hiedra(k,3,0.)
			_hiedra(10.73,7,0.)
			_hiedra(9.46,5,0.)
			_hiedra(6,5.91,PI*.5)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = MATERIAL
	m.material_override = mat
	add_child(m)
	st.clear()

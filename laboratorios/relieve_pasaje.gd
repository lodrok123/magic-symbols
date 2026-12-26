extends "res://laboratorios/piedra_viva_bosque.gd"
# Piedra tallada del pasadizo. Exclusivamente visual, sin cuerpos ni áreas.
const PISO := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 posicion;
void vertex(){posicion=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
""" + PATINA + """
void fragment(){
	vec3 p = posicion;
	float veta = mancha_roca(p*vec3(4.1,2.1,6.1));
	float poro = mancha_roca(p*25.);
	float grano = mancha_roca(p*61.);
	float quebrado = smoothstep(.57,.74,poro*.56+grano*.44);
	float musgo = smoothstep(.48,.75,mancha_roca(p*1.52)*.64+.24*poro+.24*(1.-COLOR.a));
	vec3 piedra = mix(COLOR.rgb,vec3(.113,.143,.049),musgo*.68);
	ALBEDO = piedra*(.50+.56*veta+.29*poro+.11*grano-.16*quebrado);
	float relieve = .051*veta+.012*poro+.002*grano-.004*quebrado;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 t = cross(dy,NORMAL), b = cross(NORMAL,dx);
	float det = dot(dx,t);
	NORMAL = normalize(NORMAL-sign(det)*(dFdx(relieve)*t+dFdy(relieve)*b)/max(abs(det),.0000001));
	ROUGHNESS = clamp(.68+.21*poro+.15*musgo-.2*veta,.48,.99);
	SPECULAR = .31;
	EMISSION = piedra*.091*COLOR.a;
}
"""
var centros := {}
var losas := 0

func _centro(c:Vector2i) -> Vector2:
	if not centros.has(c):
		centros[c] = Vector2(c)+Vector2(rng.randf_range(.16,.84),rng.randf_range(.18,.82))
	return centros[c]

# Recorta por la mediatriz de cada vecino. Las dos piedras comparten la
# misma junta, pero cada una tiene su propio bisel, inclinación y desgaste.
func _cortar(poly:PackedVector2Array,v:Vector2) -> PackedVector2Array:
	var res := PackedVector2Array()
	var limite := v.length_squared()*.5
	var a := poly[poly.size()-1]
	var da := a.dot(v)-limite
	for b in poly:
		var db := b.dot(v)-limite
		if (da>0.)!=(db>0.):
			res.append(a.lerp(b,da/(da-db)))
		if db<=0.:
			res.append(b)
		a=b
		da=db
	return res

func calzada(eje:Dictionary) -> void:
	rng.seed = 4739
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paso := Terreno3D.casilla*.5
	# Conserva la semilla y las losas existentes. Completa al final sólo
	# los huecos de la galería y de los accesos a los dos mecanismos.
	var pendientes := {}
	var tramos := eje.keys()
	var indice := 0
	while indice<tramos.size():
		var c:Vector2i=tramos[indice]
		var completar := indice>=eje.size()
		indice+=1
		for i in 4:
			if completar and not pendientes[c].has(i):
				continue
			var id:Vector2i = c*2+Vector2i(i%2,i/2)
			var centro := _centro(id)
			if not completar and rng.randf()<.17:
				if (c.x>=20 and c.x<=30 and c.y>=37 and c.y<=41) or (c.x>=10 and c.x<=13 and c.y==44) or (c.x==55 and c.y>=19 and c.y<=22):
					if not pendientes.has(c):
						pendientes[c]=[]
						tramos.append(c)
					pendientes[c].append(i)
				continue
			var poly := PackedVector2Array([Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)])
			for x in range(-2,3):
				for z in range(-2,3):
					if x!=0 or z!=0:
						poly = _cortar(poly,_centro(id+Vector2i(x,z))-centro)
			var alto := rng.randf_range(.059,.127)
			var pendiente := Vector2(rng.randf_range(-.034,.034),rng.randf_range(-.037,.037))
			var junto := rng.randf_range(.865,.976)
			var tono := Color(.205,.172,.12).lerp(Color(.402,.36,.25),rng.randf())
			var base := Vector3(centro.x*paso,Terreno3D.alto_suelo,centro.y*paso)
			var exterior := PackedVector3Array()
			var interior := PackedVector3Array()
			for punto in poly:
				var p := punto*paso*junto
				var erosion := 0.
				# Recoger los bordes dentro del trazado, sin tapar la base de las paredes.
				for intento in 5:
					var vecino := Terreno3D.celda_de(base+Vector3(p.x,0,p.y))
					if eje.has(vecino):
						break
					p *= .84
					erosion += .019
				var h := alto+p.dot(pendiente)-erosion
				var bisel := rng.randf_range(.095,.191)
				exterior.append(base+Vector3(p.x,h-.061,p.y))
				interior.append(base+Vector3(p.x*(1.-bisel),h-rng.randf_range(0,.022),p.y*(1.-bisel)))
			var pico := base+Vector3.UP*(alto+.018)
			for k in poly.size():
				var j := (k+1)%poly.size()
				var a := exterior[k]
				var b := exterior[j]
				var u1 := interior[k]
				var u2 := interior[j]
				_cara(Vector3(a.x,base.y-.06,a.z),a,b,Vector3(b.x,base.y-.06,b.z),Color(tono.darkened(.54),.12))
				_cara(a,u1,u2,b,Color(tono.lightened(.026),.54))
				_cara(u1,pico,pico,u2,tono)
			losas+=1
	var mi := MeshInstance3D.new()
	mi.mesh=st.commit()
	var mat := ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=PISO
	mi.material_override=mat
	add_child(mi)
	st.clear()

func jamba(semilla:int,lado:int) -> void:
	_inicio(semilla)
	# El eje local Z mira al hueco. Los contrafuertes quedan en la roca.
	var altura := 2.02 if lado>0 else 2.69
	_bloque(Vector3(0,.18,0),Vector3(1.92,.45,1.26),OSCURA,.017)
	_bloque(Vector3(0,.47,.03),Vector3(1.67,.22,1.15),GRIS,-.035)
	for i in 5:
		var h := (altura-.59)/5.
		_bloque(Vector3(.026*sin(i*3.),.59+h*(i+.5),.054),Vector3(1.31+rng.randf_range(-.12,.08),h-.015,1.01),GRIS.lerp(CLARA,rng.randf()*.51),rng.randf_range(-.046,.046),rng.randf_range(-.03,.03))
	_bloque(Vector3(0,altura+.05,.05),Vector3(1.52,.19,1.11),OSCURA)
	_bloque(Vector3(0,altura+.27,.04),Vector3(1.73,.29,1.21),CLARA,.037,.04*lado)
	# Arranque fracturado del arco. No se atraviesa el vano con el dintel.
	_bloque(Vector3(.02,1.93,.48),Vector3(.88,.36,.78),GRIS,.015,.025)
	_bloque(Vector3(.04,2.18,.54),Vector3(.99,.23,.87),CLARA,-.02,-.029)
	for i in 5:
		_tapete(Vector3(rng.randf_range(-.69,.67),altura+.41,rng.randf_range(-.25,.44)),.34)
	_helecho(Vector3(-.26,altura+.39,.08),.8)
	for i in 4:
		_guia(Vector3(-.67+i*.19,altura+.42,.67),rng.randf_range(.52,1.46),.18)
	_raiz(Vector3(-.7,1.32,.42),Vector3(-.95,.01,.58),.12)
	_cerrar()


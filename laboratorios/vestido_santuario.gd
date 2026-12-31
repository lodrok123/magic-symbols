extends Node3D
## Decoración de laboratorio. Solo se copian mallas, nunca cuerpos, scripts ni áreas.
var umbrales := []
var altos := []
var nudos := []
var setos := []
var cache := {}
var grupos := []
var pilares := []
var actual: Node3D

func _pieza(id:String,x:float,z:float,ancho:float,alto:float,fondo:float,giro:=0.0,dy:=-.08) -> Node3D:
	if not cache.has(id):
		var escena:PackedScene = load("res://arte/meshy/piezas/"+id+".glb")
		var raiz := escena.instantiate()
		var mi:MeshInstance3D = raiz.find_children("*","MeshInstance3D",true,false)[0]
		var tr := mi.transform
		var padre := mi.get_parent()
		while padre is Node3D:
			tr = padre.transform * tr
			padre = padre.get_parent()
		cache[id] = [mi.mesh,tr,tr*mi.mesh.get_aabb()]
		raiz.free()
	var ficha:Array = cache[id]
	var caja:AABB = ficha[2]
	var c := Vector2i(roundi(x),roundi(z))
	var p := Terreno3D.centro_de(c,Terreno3D.y_pies(c))
	p += Vector3((x-c.x)*Terreno3D.casilla,dy,(z-c.y)*Terreno3D.casilla)
	var raiz := Node3D.new()
	actual.add_child(raiz)
	raiz.position = p
	raiz.rotation.y = deg_to_rad(giro)
	var pieza := MeshInstance3D.new()
	raiz.add_child(pieza)
	pieza.mesh = ficha[0]
	if id in ["arco_ruina","muro_ruina","columna_agrietada"]:
		var original = pieza.mesh.surface_get_material(0)
		if original is BaseMaterial3D:
			var piedra := ShaderMaterial.new()
			piedra.shader = Shader.new()
			piedra.shader.code = GRANITO
			piedra.set_shader_parameter("textura_roca",original.albedo_texture!=null)
			if original.albedo_texture!=null:
				piedra.set_shader_parameter("roca_color",original.albedo_texture)
			pieza.material_override = piedra
	var medida := Vector3(ancho,alto,fondo)
	var ajuste := Transform3D(Basis.from_scale(medida/caja.size),Vector3.ZERO)
	ajuste.origin = ajuste.basis*(-caja.get_center()+Vector3.UP*caja.size.y*.5)
	pieza.transform = ajuste*ficha[1]
	if id in ["helecho_ancho","planta_violeta","musgo_colgante","arbusto_flores","planta_hojas"]:
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		pilares.append(raiz)
	return raiz

func _macizo(x:float,z:float,k:float,lado:float) -> void:
	_pieza("arbusto_flores",x,z,1.9*k,1.12*k,1.42*k,35*lado)
	_pieza("helecho_ancho",x+.37*lado,z+.19,1.52*k,.92*k,1.47*k,-28*lado)
	_pieza("planta_violeta",x+.06*lado,z+.31,1.04*k,.67*k,.8*k,67*lado)
	_pieza("planta_hojas",x-.29*lado,z+.22,1.26*k,.81*k,1.17*k,98*lado)

func _foco(x:int,z:int,h:float,tono:String,radio:float,energia:float) -> OmniLight3D:
	var foco := OmniLight3D.new()
	actual.add_child(foco)
	var c := Vector2i(x,z)
	foco.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c)+h)
	foco.light_color = Color(tono)
	foco.omni_range = radio
	foco.light_energy = energia
	foco.omni_attenuation = 1.4
	foco.light_specular = .1
	return foco

func _grupo() -> void:
	actual = Node3D.new()
	add_child(actual)
	grupos.append(actual)

func montar() -> void:
	_crecer()
	for punto in [[15,61],[21,61],[31,82],[28,67],[31,62],[31,53],[18,52],[18,44],[23,9],[33,7]]:
		_grupo()
		_foco(punto[0],punto[1],2.65,"ffdf99",4.35,1.15)
	# La trenza se vincula a los reactivos originales, incluso los que no tienen id.
	for cadena in [[Vector2i(17,51),Vector2i.RIGHT,3],[Vector2i(29,77),Vector2i.DOWN,2],[Vector2i(23,23),Vector2i.RIGHT,4]]:
		for i in cadena[2]:
			var c:Vector2i = cadena[0]+cadena[1]*i
			var seto = get_parent().nivel.get_node("Puzles")._reactivo("seto",c)
			var raiz := PANO.new()
			add_child(raiz)
			raiz.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c))
			if cadena[1]==Vector2i.DOWN:
				raiz.rotation.y = -.24 if i==0 else .22
				raiz.position.x += .42 if i==0 else -.42
			raiz.zarzal(i,cadena[2])
			var alto := 1.
			if cadena[2]==2:
				alto = 1.24 if i==0 else .84
			elif cadena[2]==4:
				alto = [.7,.99,1.08,.87][i]
			raiz.scale.y = alto
			raiz.visible = is_instance_valid(seto)
			altos.append(alto)
			setos.append(seto)
			nudos.append(raiz)
	for umbral in [[Vector2i(29,78),Vector2i(29,77)],[Vector2i(17,51),Vector2i(18,51),Vector2i(19,51)],[Vector2i(23,21)]]:
		var luz := OmniLight3D.new()
		add_child(luz)
		var c:Vector2i = umbral[umbral.size()/2]
		luz.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c)+1.62)
		luz.light_color = Color("fff0b5")
		luz.omni_range = 4.12
		luz.light_specular = 0.
		luz.visible = false
		umbrales.append([umbral,luz,0.])
	_orillas()
	_recorrido()
	_grupo()
	# Retablo de piedra detrás de la fila. El paso al norte queda libre.
	_pieza("arco_ruina",23,28.28,5.25,4.15,1.28)
	_pieza("muro_ruina",23,28.18,3.54,2.06,1.1,7.)
	_pieza("musgo_colgante",22.48,28.53,1.91,1.42,.84,0,2.56)
	_pieza("raices_musgo",23.22,28.53,2.59,.83,1.07,6.)
	for lado in [-1,1]:
		var x:float = 23.+lado*1.77
		_pieza("muro_ruina",x,28.24,3.54,1.66 if lado<0 else 1.32,1.21,-lado*12.)
		_pieza("columna_agrietada",x,28.78,1.16,3.24 if lado<0 else 2.45,1.16,18*lado)
		_pieza("musgo_colgante",x,28.99,1.2,.92,.6,0,2.1 if lado<0 else 1.42)
		_macizo(x,29.03,.96,-lado)
		_macizo(23.+2.78*lado,30.23,.84,-lado)
		_pieza("raices_musgo",23.+lado*2.35,29.28,2.7,.67,1.54,34*lado)
	_foco(22,29,3.7,"ffcf94",4.9,.86)
	_foco(25,29,3.6,"98d5ff",5.1,.69)
	_grupo()
	# La laxe conserva el petroglifo y las aberturas entre las piedras fitas.
	for lado in [-1,1]:
		var x:float = 14.+lado*1.03
		_pieza("columna_agrietada",x,23,1.28,3.75 if lado>0 else 3.12,1.22,29*lado)
		_pieza("musgo_colgante",x,23.18,1.25,1.01,.67,0,2.45 if lado>0 else 1.98)
		_macizo(14.+lado*2.03,24.14,.92,-lado)
		_macizo(14.+lado*2.17,28.13,.91,-lado)
		_pieza("raices_musgo",14.+lado*2.96,27,2.38,.83,1.73,61*lado)
	_pieza("arco_ruina",14,23,4.25,4.32,1.15)
	_pieza("musgo_colgante",14.49,23.22,1.61,1.22,.77,0,2.98)
	# Capilla: remates fuera del hueco y del área del rebote.
	_pieza("columna_agrietada",6.48,24,1.1,2.84,1.1,25)
	_pieza("columna_agrietada",9,23,1.12,1.83,1.14,-15)

	_macizo(6.48,26.8,.82,1)
	_pieza("musgo_colgante",6.64,25.44,2.6,.65,.49,90.,1.24)
	_pieza("musgo_colgante",6.64,23.4,1.7,.58,.52,90.,1.28)
	_pieza("musgo_colgante",9.15,23.38,1.36,.74,.57,-90.,1.15)
	_macizo(7.38,22.58,.65,1)
	_macizo(9.4,23.66,.72,-1)
	_foco(14,26,4.1,"ffdcaa",5.8,1.84)
	_foco(13,23,3.2,"ffc181",5.3,1.22)
	_foco(8,24,3.6,"ffd69b",5.3,1.83)
	_foco(16,27,2.6,"91d7ff",5.1,.69)

func actualizar(p:Vector3,cam:Camera3D) -> void:
	for i in nudos.size():
		var activo:bool = is_instance_valid(setos[i]) and setos[i].estado!=Reactivo3D.EstadoObj.CONSUMIDO
		nudos[i].visible = activo
		if activo:
			nudos[i].reaccion(setos[i].is_lit,altos[i],get_process_delta_time())
	# La luz sigue el bloqueo real. En Contrafuego cuenta la puerta, no las zarzas.
	for paso in umbrales:
		var libre := true
		for c in paso[0]:
			if Terreno3D.bloqueada(c):
				libre = false
		var luz:OmniLight3D = paso[1]
		luz.visible = libre
		paso[2] = minf(6.,paso[2]+get_process_delta_time()) if libre else 0.
		var t:float = paso[2]
		luz.light_energy = smoothstep(0.,.42,t)*(1.56+2.55*(1.-smoothstep(.72,2.4,t)))
	for g in grupos:
		g.visible = g.get_child_count()>0 and p.distance_to(g.get_child(0).position)<32.
	# Oculta piezas altas interpuestas al rotar la cámara.
	var r := cam.global_position-p
	for a in pilares:
		if a.get_parent().visible:
			var d:Vector3 = a.position-p
			var t := clampf(d.dot(r)/maxf(r.length_squared(),.01),0.,1.)
			a.visible = t<.03 or (d-r*t).length()>2.35

const GRANITO := """
shader_type spatial;
uniform sampler2D roca_color : source_color, filter_linear_mipmap;
uniform bool textura_roca;
varying vec3 pos_roca;
varying vec3 normal_roca;
void vertex(){
	pos_roca = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_roca = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
""" + preload("res://presentacion/ruinas_rebote.gd").PATINA + """
void fragment(){
	vec3 fuente = textura_roca ? texture(roca_color,UV).rgb : vec3(.32,.29,.26);
	float valor = dot(fuente,vec3(.30,.57,.13));
	vec3 roca = mix(fuente,vec3(.96,.97,1.02)*valor,.71);
	ALBEDO = intemperie(pos_roca,normalize(normal_roca),roca);
	ROUGHNESS = .95;
}
"""

# Los dos pasos se diferencian por la piedra, las raíces y la temperatura de la luz.
func _recorrido() -> void:
	_grupo()
	for x in [15,21]:
		var azul:bool = x==15
		_pieza("columna_agrietada",x,35.18,1.31,2.53 if azul else 1.84,1.16,9 if azul else -12)
		_pieza("musgo_colgante",x,35.35,1.33,.83,.62,0,1.59 if azul else .91)
		_pieza("raices_musgo",x,35.17,1.85,.56,1.2,15.)
		_foco(14 if azul else 22,36,2.38,"a6eaff" if azul else "ffb95a",4.55,1.27)
	# Muro comparte la piedra de la laxe. Su fondo queda abierto al norte.
	_grupo()
	for lado in [-1,1]:
		var px:float = 18.+lado*2.
		_pieza("columna_agrietada",px,59.15,1.52,3.54 if lado<0 else 3.09,1.4,lado*13.)
		_pieza("musgo_colgante",px,59.4,1.27,.85,.67,0,2.38 if lado<0 else 1.98)
		_pieza("muro_ruina",px+lado*.62,59.09,2.68,1.18,1.15,lado*8.)
		_macizo(px+lado*.77,59.18,.79,-lado)
		_pieza("raices_musgo",px+lado*.18,59.19,1.91,.56,1.26,lado*21.)
	_foco(18,61,3.55,"ffd18d",5.65,2.06)
	_foco(16,60,2.95,"a8e4ed",4.45,1.08)
	# Las raíces solo visten bancos ya cerrados a ambos lados de los pasos.
	for tramo in [[18,45,48],[14,32,34],[29,57,59],[16,18,20],[29,76,79]]:
		_grupo()
		for z in range(tramo[1],tramo[2]+1):
			for lado in [-1,1]:
				var c := Vector2i(tramo[0]+lado,z)
				if Terreno3D.letra_de(c)!="#" and not Terreno3D.bloqueada(c):
					continue
				_pieza("raices_musgo",c.x-lado*.15,z,1.83,.56+.13*((z+c.x)%3),1.51,90.+lado*11.)
	_grupo()
	_alfeizar(9,25,true)
	_alfeizar(9,26,true)
	_foco(8,23,2.86,"ffb65c",4.35,1.33)
	_ruina(0)
	_macizo(6.26,26.86,.97,1)
	_pieza("raices_musgo",6.12,23.5,1.67,.88,2.8,12.)
	_pieza("planta_hojas",9.64,23.09,1.8,1.27,1.31,55.)
	_grupo()
	_alfeizar(8,15,true)
	_foco(10,13,2.56,"ffbd71",4.5,1.43)
	_ruina(1)
	_pieza("raices_musgo",8.06,16.91,1.09,.73,2.21,18.)

	_macizo(7.97,12.58,1.,1)
	_macizo(7.94,17.66,.94,1)
	_macizo(10.96,15.92,.88,-1)
	_pieza("raices_musgo",7.91,13.43,1.45,.67,2.46,12.)
	_foco(7,15,2.92,"ffd19a",4.25,1.01)
	_grupo()
	_alfeizar(7,5,false)
	_alfeizar(8,5,false)
	# 22/12: con la noche más oscura, desde 2,66 u de alto ya no marcaba el cuenco y no se sabía que había otra antorcha. Baja y delante: se ve a la vez que las ventanas.
	_foco(11,4,1.85,"ffbf71",3.6,5.2).position.z += .9
	_ruina(2)
	_pieza("musgo_colgante",8.91,3.14,1.74,1.01,.72,0,1.17)

	_macizo(6.07,6.53,.91,1)
	_macizo(9.76,5.08,.82,1)
	_macizo(11.25,7.12,.91,-1)
	_pieza("raices_musgo",10.18,7.09,2.61,.68,1.61,8.)
	_foco(7,6,2.8,"ffcf87",4.62,1.1)

func _ruina(id:int) -> void:
	var fabrica := preload("res://presentacion/ruinas_rebote.gd").new()
	actual.add_child(fabrica)
	fabrica.montar(id)

func _alfeizar(x:int,z:int,vertical:bool) -> void:
	var c := Vector2i(x,z)
	var repisa := Node3D.new()
	actual.add_child(repisa)
	repisa.position = Terreno3D.centro_de(c,Terreno3D.y_pies(c))
	if vertical:
		repisa.rotation.y = PI*.5
	# Dos piezas de granito y un canto claro, sin colisión ni nada sobre el tiro.
	for i in 3:
		var bloque := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = [Vector3(2.24,.23,.48),Vector3(2.28,.09,.52),Vector3(1.58,.021,.44)][i]
		# El modelo roto deja medio módulo adicional libre en los extremos.
		var inicio:bool = (x==8 and vertical) or (x==7 and not vertical)
		var ultimo:bool = (x==8 and vertical) or (x==8 and not vertical)
		var izq := .98 if inicio else 0.
		var der := .98 if ultimo else 0.
		caja.size.x += izq+der
		bloque.position.x = (der-izq)*.5
		var material := StandardMaterial3D.new()
		material.albedo_color = [Color("54514a"),Color("897f6c"),Color("b1a992")][i]
		material.roughness = .87
		caja.material = material
		bloque.mesh = caja
		bloque.position.y = [.105,.259,.316][i]
		repisa.add_child(bloque)
	var luz := _foco(x,z,1.26,"ffebbc",2.58,.33)
	luz.position += Vector3(.0,0,.49) if not vertical else Vector3(.49 if x==9 else -.49,0,0)

const PANO := preload("res://laboratorios/piedra_viva_bosque.gd")
# x, z, giro y número de hiladas de cada sillar. Se sitúan en el límite
# cerrado de la escena horneada, nunca en el recorrido de los hechizos.
const BANCOS := [
	[21.19,29.89,90,"322"],[24.81,29.89,-90,"233"],
	[20.19,31.42,90,"22312"],[25.81,31.42,-90,"12221"],
	[12.64,30.78,0,"1232"],[15.48,30.78,0,"3211"],
	[11.18,30,90,"32"],[16.82,30,-90,"23"],
	# Santuario de Muro. El acceso central se abre entre los machones.
	[15.12,59.22,0,"343332"],[20.87,59.22,0,"332343"],
	[15.19,59.88,90,"322"],[20.81,59.88,-90,"223"],
	[14.23,61.51,90,"3343332332"],[21.77,61.5,-90,"2334323332"],
	[14.73,63.14,180,"2332"],[21.27,63.14,180,"2332"],
	[29,82.23,0,"12355421"],
	[32.95,82.23,0,"2312"],
	[26.23,85.6,90,"12132"],
	[34.77,87.6,-90,"1211"],
	[27.68,79.23,0,"1232"],
	[30.47,79.23,0,"43211"],
	[28.23,76.8,90,"1122"],
	[29.77,77.4,-90,"123"],
	[21.23,70,90,"1233512"],
	[25.57,66.23,0,"11235421"],
	[31.77,71,-90,"1221"],
	[29.64,66.23,0,"1211"],
	[27.33,61.23,0,"1132"],
	[33.88,61.23,0,"211"],
	[24.23,64.12,90,"1231"],
	[29.67,50.23,0,"124321"],
	[33.16,50.23,0,"12355421"],
	[27.39,52.35,90,"1221"],
	[34.77,54,-90,"122"],
	[16.23,51.25,90,"125431"],
	[19.77,51,-90,"12321"],
	[15.33,52.23,0,"211"],
	[20.77,52.23,0,"121"],
	[12.23,39,90,"12455321"],
	[22.77,41,-90,"1231"],
	[18.5,35.23,0,"11344321"],
	[21.27,21.23,0,"1232"],
	[24.68,21.23,0,"23421"],
	[26.23,20.36,-90,"12321"],
	[25.7,25.77,180,"1221"],
	[20.93,7.23,0,"234665321"],
	[14.23,11,90,"12342"],
	[24.77,13,-90,"123321"],
	[18.25,16.77,180,"1211"],
	[26.86,8.23,0,"1221"],
	[31.35,3.23,0,"12421"],
	[35.82,3.23,0,"1134321"],
	[37.77,6.51,-90,"1221"],
	[30.6,9.77,180,"1211"],
	[17.23,46.6,90,"121"],
	[18.77,48,-90,"121"],
	[13.23,32.85,90,"112"],
	[22.23,58.74,90,"121"]
]
# tramos realmente apoyados en la coronación de muros existentes
const CORNISAS := [
	[26.95,61,0,1.74,2.1,.18],[29.02,61,0,1.74,2.31,.18],
	[30.63,61,0,1.74,1.05,.18],[32.6,61,0,1.74,1.03,.18],[34,61,0,1.74,1.29,.18],
	[8,13.13,-90,1.85,2.7,.32],[8,16.98,-90,1.85,2.48,.32],
	[11,15.55,-90,1.86,3.8,.33],[6,24.5,90,1.86,3.77,.33],
	[6.91,22,0,1.87,1.56,.31],[7.38,3,0,1.85,2.61,.32],
	[10.86,7,0,1.85,1.86,.31],[6,5.82,90,1.85,2.64,.32],
	[21.23,28.78,0,3.08,.7,.41],[24.77,28.78,0,2.31,.63,.36],
	[16,59.15,0,3.38,.73,.45],[20,59.15,0,2.95,.71,.45],
	[13,23,0,2.97,.65,.42],[15,23,0,3.61,.64,.4]
]
var margenes := {}
func _crecer() -> void:
	var mapa := FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/Bosque01Prototipo01.txt").split("\n")
	for f in BANCOS+CORNISAS:
		var banco:bool = f.size()==4
		var c := Vector2i(roundi(f[0]),roundi(f[1]))
		var pieza := PANO.new()
		pieza.position = Vector3((f[0]+.5)*Terreno3D.casilla,Terreno3D.y_pies(c),(f[1]+.5)*Terreno3D.casilla)
		pieza.rotation.y = deg_to_rad(f[2])
		var semilla := c.y*103+c.x*7
		if banco:
			var alturas := []
			var valido := true
			for i in f[3].length():
				var dx:float = (i-(f[3].length()-1)*.5)*.84
				for lado in [-.42,.42]:
					for frente in [-.48,.48]:
						var k := Terreno3D.celda_de(pieza.transform*Vector3(dx+lado,0,frente))
						if mapa[k.y][k.x]!="#" or not (Terreno3D.bloqueada(k) or Terreno3D.letra_de(k)=="#"):
							valido = false
				alturas.append(int(f[3][i]))
			if not valido:
				pieza.free()
				continue
			if c == Vector2i(27,52):
				pieza.position.y -= .16
			pieza.banco(alturas,semilla)
			margenes[c]=true
		else:
			pieza.cornisa(f[3],f[4],f[5],semilla)
		_grupo()
		actual.add_child(pieza)
	print("BOSQUE C · muros en márgenes cerrados ",margenes.size()," / ",BANCOS.size()," · cornisas ",CORNISAS.size())

func _orillas() -> void:
	for f in [[16.67,60.31,55],[19.41,59.9,-51],[15.81,62.76,112],[20.16,62.94,-112],
			[21.88,30.31,47],[24.19,30.23,-48],[21.22,32.43,83],[24.9,32.63,-82],
			[12.71,28.27,60],[15.37,28.41,-63],[13.31,30.37,107],[14.79,30.2,-114],
			[29.55,83.37,61],[31.86,84.82,-97],[28.52,79.48,81],[29.53,80.41,-84],
			[17.36,52.61,65],[19.44,52.03,-67],[17.56,46.84,93],[18.44,45.22,-91],
			[14.66,36.16,-70],[21.26,36.02,69],[25.88,9.43,178],[28.4,8.63,0]]:
		var c := Vector2i(roundi(f[0]),roundi(f[1]))
		var pieza := PANO.new()
		pieza.position = Vector3((f[0]+.5)*Terreno3D.casilla,Terreno3D.y_pies(c),(f[1]+.5)*Terreno3D.casilla)
		pieza.rotation.y = deg_to_rad(f[2])
		pieza.ribera(c.y*43+c.x,.92)
		_grupo()
		actual.add_child(pieza)


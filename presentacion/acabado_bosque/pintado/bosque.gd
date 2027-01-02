extends Node3D
## Acabado común del bioma. Los sectores son visuales y no añaden colisión.
const Setos = preload("setos.gd")
const Campo = preload("campo.gd")
const Musgo = preload("musgo.gd")
const Hierbas = preload("hierbas.gd")
const Flora = preload("flora.gd")
const Copas = preload("copas.gd")
const Pintura = preload("pintura.gd")
const Casillas = preload("casillas.gd")
const PASO := 10
const SELLOS_US := 2000      ## tope por fotograma al aplicar los sellos de musgo
const TEX := preload("pinceles.png")
const HOJAS := preload("hojas4.png")
const CIELO := preload("AO.png")
var current_scene
var mat: ShaderMaterial
var campo := Campo.new()
var musgo: Musgo
var cielo := Image.new()
var datos := {}
var grupos := {}
var sectores := {}
var cola: Array[Vector2i] = []
var sector := Vector2i(-999,-999)
var windmat:=ShaderMaterial.new()
var dustmat:=ShaderMaterial.new()
var tinta := ShaderMaterial.new()
var reloj := 0.0
var huella: ImageTexture
var listo := false
var obra: Obra      ## el sector que va por el hilo o se está montando; solo uno a la vez

## 2/1/2027: andando, sembrar un sector en el hilo principal daba un parón cada 10 u. Los vértices se calculan en un hilo y aquí se entregan de a poco.
class Obra extends RefCounted:
	var k: Vector2i
	var f: Node3D
	var h: Node3D
	var borde: Node3D
	var anclajes: Dictionary
	var tarea := -1
	var fase := 0
	var sello := 0

func iniciar(scene, paint):
	current_scene=scene
	mat=scene._mat_suelo
	if not mat.shader.code.contains("ALBEDO = col * brillo"):return
	for key in ["mapa","lab_mapa","lab_base"]:
		var t:=mat.get_shader_parameter(key) as Texture2D
		if not t:return
		datos[key]=t.get_image()
	if scene.nivel=="Bosque_01" and scene._lado==52:
		cielo=CIELO.get_image()
		cielo.convert(Image.FORMAT_R8)
	campo.bake(scene,mat,cielo)
	cielo.generate_mipmaps()
	var luz:=ImageTexture.create_from_image(cielo)
	subdivide7()
	var suelo:=_suelo(mat.shader.code)
	mat.shader=Pintura.new().build(suelo)
	for key in campo.maps:mat.set_shader_parameter(key,campo.maps[key])
	mat.set_shader_parameter("tinta2",TEX)
	mat.set_shader_parameter("cielo3",luz)
	mat.set_shader_parameter("hojas4",HOJAS)
	mat.set_shader_parameter("orla4",true)
	mat.set_shader_parameter("fase7",5)
	Copas.new().setup(scene,paint,TEX,campo.maps)
	musgo=Musgo.new()
	add_child(musgo)
	musgo.configure(scene,TEX,luz)
	huella=ImageTexture.create_from_image(musgo.mask)
	mat.set_shader_parameter("huella6",huella)
	var seto:=scene._props.get_node_or_null("setos_borde") as MultiMeshInstance3D
	if seto and seto.visible and not scene._setos.is_empty():
		grupos=Setos.indexar(scene._setos,PASO)
		if not grupos.is_empty():
			tinta.shader=Shader.new()
			tinta.shader.code=Setos.SH
			tinta.set_shader_parameter("stroke9",TEX)
			seto.hide()
	windmat.shader=Shader.new()
	windmat.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled;
	const int fase=5;
	uniform float reloj;
	uniform vec3 actor;
	varying vec3 mundo;
	void vertex(){
		mundo=VERTEX;
		if(fase>=4){
			float t=reloj*1.35-dot(VERTEX.xz,vec2(.73,.38));
			float h=smoothstep(.09,.31,VERTEX.y-1.035);
			vec2 delta=VERTEX.xz-actor.xz;
			VERTEX.xz+=h*(vec2(.056,.026)*(sin(t)+.36*sin(t*3.1+VERTEX.x*2.))+.18*delta*(1.-smoothstep(.15,.84,length(delta))));
		}
	}
	void fragment(){
		vec3 c=COLOR.rgb;
		// Sin el max, pow da NaN en algunos vértices y el bloom lo convierte en manchas blancas.
		if(OUTPUT_IS_SRGB==false)c=pow(max(c,vec3(.001)),vec3(2.2));
		float edge=smoothstep(.08,.38,mundo.y-1.035);
		c*=.77+.34*edge;
		if(fase>=4)c+=vec3(.11,.12,.021)*edge*(.5+.5*sin(mundo.x*.76+mundo.z*.49-reloj*.83));
		if(fase>=5)c*=mix(vec3(.76,.93,1.08),vec3(1.09,1.05,.83),smoothstep(.1,.9,.5+.5*sin(mundo.x*.38+mundo.z*.42)));
		ALBEDO=c;
	}"""
	dustmat.shader=Shader.new()
	dustmat.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled;
	uniform float reloj;
	void vertex(){
		float a=reloj+VERTEX.z*2.;
		VERTEX+=vec3(.31*sin(a),.16*cos(1.3*a),.23*cos(a));
	}
	void fragment(){ALBEDO=COLOR.rgb*1.3;ALPHA=.72;}"""
	listo=true
	if DisplayServer.get_name() != "headless":
		_instalar_fraga.call_deferred()
	_process(0.)

func _process(delta:float):
	if not listo or not is_instance_valid(current_scene._jugador):return
	var p:Vector3=current_scene._jugador.global_position
	var foco:=Vector2(p.x,p.z)
	var nuevo:=Vector2i((foco/PASO).floor())
	var salto:=false
	if sector!=nuevo:
		# La primera vez también es un salto (sector parte de -999).
		salto=absi(nuevo.x-sector.x)>1 or absi(nuevo.y-sector.y)>1
		sector=nuevo
		cola.clear()
		if salto:
			for k:Vector2i in sectores.keys():
				if _lejos(k):
					sectores[k].queue_free()
					sectores.erase(k)
		var limite:=ceili(current_scene._lado*current_scene.S/PASO)
		for y in range(-2,3):
			for x in range(-2,3):
				var k:=sector+Vector2i(x,y)
				if k.x<0 or k.y<0 or k.x>=limite or k.y>=limite or sectores.has(k):continue
				if obra and obra.k==k:continue
				cola.append(k)
		cola.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(sector)<b.distance_squared_to(sector))
		if salto:
			# Completar el primer anillo antes de mostrar la zona.
			if obra and obra.k.distance_squared_to(sector)<=2:_terminar_obra()
			while not cola.is_empty() and cola[0].distance_squared_to(sector)<=2:
				_crear(cola.pop_front())
			huella.update(musgo.mask)
	if not salto:_liberar_uno()
	if not salto or obra==null:_avanzar_obra()
	reloj+=delta
	mat.set_shader_parameter("foco7",foco)
	mat.set_shader_parameter("reloj7",reloj)
	windmat.set_shader_parameter("actor",p)
	windmat.set_shader_parameter("reloj",reloj)
	dustmat.set_shader_parameter("reloj",reloj)

func _crear(k:Vector2i):
	var first:=k*PASO
	var f:=Flora.new()
	sectores[k]=f
	add_child(f)
	f.grow(current_scene,campo.fields,first,PASO,_anclajes(k),windmat,dustmat)
	var h:=Hierbas.new()
	f.add_child(h)
	h.moss=musgo
	h.plant(current_scene,datos,cielo,first,PASO)
	if grupos.has(k):
		var borde:=Setos.new()
		f.add_child(borde)
		borde.generar(grupos[k],tinta,campo.fields.prox7,current_scene._lado*current_scene.S)

func _anclajes(k:Vector2i)->Dictionary:
	var anclajes:={}
	for loc:Vector3 in musgo.anchors:
		if Vector2i((Vector2(loc.x,loc.z)/PASO).floor())==k:anclajes[loc]=musgo.anchors[loc]
	return anclajes

func _lejos(k:Vector2i)->bool:
	return absi(k.x-sector.x)>2 or absi(k.y-sector.y)>2

## Andando, como mucho un sector liberado por fotograma.
func _liberar_uno():
	for k:Vector2i in sectores:
		if _lejos(k):
			sectores[k].queue_free()
			sectores.erase(k)
			return

func _preparar(k:Vector2i)->Obra:
	var o:=Obra.new()
	o.k=k
	# Fuera del árbol hasta que se montan: así el hilo puede usarlos.
	o.f=Flora.new()
	o.h=Hierbas.new()
	if grupos.has(k):o.borde=Setos.new()
	o.anclajes=_anclajes(k)
	var foto:=Casillas.new(current_scene,k*PASO,PASO)
	o.tarea=WorkerThreadPool.add_task(_calcular.bind(o,foto,current_scene._lado*current_scene.S),false,"Bosque pintado: sector")
	return o

## En un hilo: solo lee la foto de las casillas, las imágenes horneadas y `grupos`.
func _calcular(o:Obra,foto:Casillas,ancho:float):
	var first:=o.k*PASO
	o.f.calcular(foto,campo.fields,first,PASO,o.anclajes)
	o.h.calcular(foto,datos,cielo,first,PASO)
	if o.borde:o.borde.calcular(grupos[o.k],campo.fields.prox7,ancho)

## Un paso por fotograma: primero el sector siguiente de la cola; después, una malla, los sellos o la huella.
func _avanzar_obra():
	if obra==null:
		while not cola.is_empty():
			var k:Vector2i=cola.pop_front()
			if not sectores.has(k):
				obra=_preparar(k)
				return
		return
	if obra.tarea>=0:
		if not WorkerThreadPool.is_task_completed(obra.tarea):return
		_esperar_obra()
	if _lejos(obra.k):_descartar_obra()
	else:_montar_paso()

func _esperar_obra():
	if obra.tarea>=0:
		WorkerThreadPool.wait_for_task_completion(obra.tarea)
		obra.tarea=-1

func _montar_paso():
	var o:=obra
	if o.fase==0:
		add_child(o.f)
		o.fase=1
		var hay_viento:bool=not o.f._viento.is_empty()
		o.f.montar_viento(windmat)
		if hay_viento:return
	if o.fase==1:
		o.f.montar_polvo(dustmat)
		o.fase=2
	elif o.fase==2:
		o.f.add_child(o.h)
		o.h.montar()
		o.fase=3
	elif o.fase==3 and o.borde:
		o.f.add_child(o.borde)
		o.borde.montar(tinta)
		o.fase=4
	elif o.fase<5:
		var desde:=Time.get_ticks_usec()
		var sellos:Array=o.h.sellos
		while o.sello<sellos.size() and Time.get_ticks_usec()-desde<SELLOS_US:
			musgo.stamp(sellos[o.sello][0],sellos[o.sello][1],true)
			o.sello+=1
		if o.sello>=sellos.size():o.fase=5
	else:
		huella.update(musgo.mask)
		sectores[o.k]=o.f
		obra=null

## Un salto necesita ya el sector que está en curso: se espera al hilo y se monta entero.
func _terminar_obra():
	_esperar_obra()
	while obra!=null:_montar_paso()

func _descartar_obra():
	_esperar_obra()
	for n in [obra.h,obra.borde]:
		if n and n.get_parent()==null:n.free()
	if obra.f.get_parent()==null:obra.f.free()
	else:obra.f.queue_free()
	obra=null

# Toda tarea tiene que esperarse, o WorkerThreadPool pierde memoria.
func _exit_tree():
	if obra!=null:_descartar_obra()

func _suelo(src:String)->Shader:
	var anchor := "ALBEDO = col * brillo"

	src = src.replace("shader_type spatial;", "shader_type spatial;\nuniform sampler2D tinta2 : repeat_enable, filter_linear_mipmap_anisotropic;")
	src = src.replace(anchor,"""// Pigmentos y trazos en coordenadas del mundo. Solo en superficie seca.
	vec2 p2 = pm_real;
	vec4 mancha2 = texture(tinta2,p2*0.085);
	vec4 pincel2 = texture(tinta2,p2*0.19+mancha2.rr*0.055);
	vec4 punta2 = texture(tinta2,mat2(vec2(.96,.28),vec2(-.28,.96))*p2*.37);
	float sol2 = smoothstep(.27,.73,mancha2.r*.64+pincel2.r*.28+mancha2.g*.08);
	float seco2 = (1.-smoothstep(.015,.23,max(max(q,mo),he)))*smoothstep(lab_nivel+.025,lab_nivel+.16,pm.y)*(1.-w.a)*(1.-.85*humedad_lab);
	float lado2 = smoothstep(.13,.84,max(w.b,lab.g)+.34*(pincel2.r-.5)+.12*(pincel2.g-.35));
	float borde2 = 4.*lado2*(1.-lado2);
	float hoja2 = smoothstep(.21,.76,pincel2.b+.4*(punta2.b-.22)+.38*(mancha2.r-.5));
	float grava2 = smoothstep(.34,.83,pincel2.a+.36*punta2.a);
	float carga2 = smoothstep(.2,.82,pincel2.g*.7+punta2.g*.3);
	vec3 prado2 = mix(vec3(.58,.8,1.19),vec3(1.48,1.21,.68),sol2);
	vec3 arcilla2 = mix(vec3(.67,.70,.91),vec3(1.24,1.17,.92),sol2);
	vec3 tinte2 = mix(prado2,arcilla2,lado2);
	vec3 pintado2 = col*tinte2*(.86+.36*carga2+.16*(mancha2.g-.32));
	float valor2 = max(.035,dot(col,vec3(.27,.62,.11)));
	pintado2 += valor2*(vec3(.49,.53,.10)*hoja2*(1.-lado2)+vec3(.55,.47,.33)*grava2*lado2);
	pintado2 = mix(pintado2,valor2*vec3(.75,1.17,.31),borde2*hoja2*.74);
	pintado2 *= mix(vec3(1.),vec3(.72,.86,1.03),clamp(base_lab.r*.65+copa_lab*.4,0.,1.));
	col = mix(col,pintado2,seco2);
	""" + anchor)
	src = src.replace("NORMAL_MAP = nr * 0.5 + 0.5;", """float altura2 = (pincel2.g*.36+hoja2*(1.-lado2)*.38+grava2*lado2*.52);
	vec2 grad2 = vec2(dFdx(altura2),dFdy(altura2));
	nr = normalize(nr+vec3(clamp(grad2,vec2(-.22),vec2(.22))*seco2*.33,0.));
	NORMAL_MAP = nr * 0.5 + 0.5;""")
	var soft:=src.replace("col = mix(col,pintado2,seco2);","""float camino3 = smoothstep(.18,.86,max(w.b,lab.g))*(1.-w.a);
	vec3 seda3 = col * mix(vec3(.84,.86,.96),vec3(1.13,1.08,.98),sol2);
	seda3 += valor2 * vec3(.14,.11,.07)*grava2;
	pintado2 = mix(pintado2,seda3,camino3*.48);
	col = mix(col,pintado2,seco2);""").replace("seco2*.33","seco2*.33*(1.-camino3*.42)")
	var full:=Shader.new()
	full.code=soft.replace("shader_type spatial;","shader_type spatial;\nuniform sampler2D cielo3 : filter_linear_mipmap,repeat_disable;").replace("col = mix(col,pintado2,seco2);","""float oc3 = 1.-texture(cielo3,pm_real/(celda*lado)).r;
	vec3 volumen3 = vec3(1.055,1.042,1.004)-vec3(.86,.67,.40)*oc3;
	pintado2 *= mix(vec3(1.),volumen3,1.-.45*base_lab.r);
	col = mix(col,pintado2,seco2);""")
	var sc:=full.code.replace("shader_type spatial;","shader_type spatial;\nuniform sampler2D hojas4 : repeat_enable,filter_linear_mipmap_anisotropic;\nuniform bool orla4 = false;")
	sc=sc.replace("vec4 pincel2 = texture(tinta2,p2*0.19+mancha2.rr*0.055);","""vec2 flujo4 = texture(tinta2,p2*.031+vec2(.42,.27)).rg;
	vec2 pliego4 = p2 + (flujo4-.5)*vec2(1.05,.26) + vec2(.23*sin(p2.y*.78),.2*sin(p2.x*1.12));
	vec4 fibra4 = texture(tinta2,pliego4*.19+mancha2.rr*.055);
	vec4 giro4 = texture(tinta2,mat2(vec2(.73,-.68),vec2(.68,.73))*pliego4*.227+.31);
	vec4 pincel2 = mix(fibra4,giro4,smoothstep(.35,.65,flujo4.r*.64+mancha2.r*.36));""")
	sc=sc.replace("col = mix(col,pintado2,seco2);","""if(orla4){
		vec4 brote4 = texture(hojas4,pliego4*.143+.08);
		float banda4 = 4.*camino3*(1.-camino3);
		float manojos4 = smoothstep(.33,.72,brote4.a*.66+mancha2.r*.34);
		float claro4 = smoothstep(.22,.74,flujo4.r*.62+mancha2.r*.38);
		vec3 esmalte4 = mix(vec3(.71,.91,1.15),vec3(1.29,1.11,.76),claro4);
		pintado2 *= mix(vec3(1.),esmalte4,(1.-camino3)*.84);
		float orilla4 = smoothstep(.04,.77,banda4+.26*(pincel2.r-.5))*(1.-w.g);
		vec3 tallos4 = mix(vec3(.42,.71,.22),vec3(1.17,1.42,.34),hoja2)*valor2;
		pintado2 = mix(pintado2,tallos4,orilla4*manojos4*(.36+.56*hoja2));
		float densidad4 = clamp(.09+.77*orilla4+.52*copa_lab+.39*oc3+.26*(1.-camino3),0.,1.);
		float hojas_vis4 = smoothstep(.26,.83,brote4.r)*densidad4*(.46+.54*manojos4);
		vec3 pigmento4 = mix(vec3(.82,.43,.12),vec3(1.85,1.32,.37),brote4.g);
		pigmento4 = mix(pigmento4,vec3(.69,1.34,.27),smoothstep(.72,.93,brote4.g)*(1.-camino3));
		pintado2=mix(pintado2,pigmento4*(valor2+.038)*(.49+brote4.b),hojas_vis4);
	}
	col = mix(col,pintado2,seco2);""")
	var s6:=Shader.new()
	s6.code=sc.replace("shader_type spatial;","shader_type spatial;\nuniform sampler2D huella6 : repeat_disable,filter_linear_mipmap;\n").replace("col = mix(col,pintado2,seco2);","""vec2 contacto6=texture(huella6,pm_real/(celda*lado)).rg;
	float mancha6=pincel2.r*.65+pincel2.g*.20+punta2.g*.10+punta2.b*.05;
	float isla6=smoothstep(.32,.68,contacto6.r+(mancha6-.45)*.86);
	vec3 manto6=mix(vec3(.026,.066,.023),vec3(.245,.336,.051),smoothstep(.31,.67,mancha6+.09));
	manto6*=(.73+.36*(1.-oc3))*(.88+.23*punta2.g);
	pintado2=mix(pintado2,manto6,isla6*.73);
	pintado2*=1.-.40*contacto6.g-.21*contacto6.r;
	pintado2=mix(pintado2,manto6,contacto6.g*.32*smoothstep(.25,.55,mancha6));
	col = mix(col,pintado2,seco2);""")
	return s6

func subdivide7():

	var grid:=12
	for mi in current_scene.find_children("*","MultiMeshInstance3D",true,false):
		var mm:MultiMesh=mi.multimesh
		if mm==null or mm.mesh==null:continue
		var mesh:Mesh=mm.mesh
		if mesh.get_surface_count()!=2 or mesh.surface_get_material(0)!=mat:continue
		var b:=mesh.get_aabb()
		if absf(b.size.x-2.3)>.02 or absf(b.size.z-2.3)>.02:continue
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		for y in grid+1:
			for x in grid+1:
				var p:=Vector3(b.position.x+b.size.x*x/grid,b.end.y,b.position.z+b.size.z*y/grid)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p.x,p.z))
				st.add_vertex(p)
		for y in grid:
			for x in grid:
				var k:=y*(grid+1)+x
				for idx in [k,k+1,k+grid+2,k,k+grid+2,k+grid+1]:st.add_index(idx)
		var out:=st.commit()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(1))
		out.surface_set_material(1,mesh.surface_get_material(1))
		mm.mesh=out

# El acabado se activa desde el bioma, también para los mapas regenerados.
func _instalar_fraga():
	if not is_instance_valid(current_scene) or current_scene.has_node("FragaLuz"):
		return
	var mapa := String(current_scene.nivel)
	if not (mapa.begins_with("Bosque") or (mapa.begins_with("Pt") and mapa.contains("Bosque"))):
		return
	var luz_fraga := preload("res://presentacion/acabado_bosque/fraga_luz.gd").new()
	luz_fraga.name = "FragaLuz"
	current_scene.add_child(luz_fraga)
